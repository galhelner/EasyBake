import { readFile } from 'fs/promises';
import axios from 'axios';
import { resolve } from 'path';
import prisma from '../lib/prismaClient';
import { ensureIngredients, getIngredientDisplayName } from '../lib/dbHelpers';
import { DEFAULT_RECIPE_IMAGE_URL, deleteImageByPublicUrl, uploadImage } from './storage.service';
import logger from '../lib/logger';
import { AppError } from '../utils/errors';

const AI_SERVICE_BASE_URL = (process.env.AI_SERVICE_URL ?? 'http://127.0.0.1:8000/api').replace(/\/$/, '');
const SEARCH_MAX_DISTANCE = Number(process.env.SEARCH_MAX_DISTANCE ?? '0.5');

interface EmbeddingApiResponse {
  embedding: number[];
}

interface HealthScoreApiResponse {
  health_score: number;
}

export interface IngredientDTO {
  name: string;
  nameHe?: string | null;
  amount?: string;
}

export interface IngredientSuggestionDTO {
  name: string;
  nameHe?: string | null;
}

export interface RecipeDTO {
  id: string;
  title: string;
  instructions: string[];
  healthScore: number;
  imageUrl: string;
  authorId: string;
  ingredients: IngredientDTO[];
  folderId?: string | null;
  recipeBy?: string | null;
}

export interface RecipeInput {
  authId: string;
  title: string;
  instructions: string[];
  ingredients: { name: string; amount?: string }[];
  healthScore?: number;
  folderId?: string | null;
  recipeBy?: string;
  file?: Express.Multer.File;
  removeImage?: boolean;
}

interface NormalizedIngredient {
  name: string;
  amount?: string;
}

const toVectorLiteral = (embedding: number[]): string =>
  `[${embedding.map((value) => Number(value).toString()).join(',')}]`;

const buildRecipeEmbeddingText = (
  title: string,
  ingredientNames: string[],
  instructions: string[],
  recipeBy?: string | null,
): string =>
  `Title: ${title}\nIngredients: ${ingredientNames.join(', ')}\nInstructions: ${instructions.join(' ')}${recipeBy ? `\nCreated by: ${recipeBy}` : ''}`;

const generateEmbedding = async (text: string): Promise<number[]> => {
  logger.info('Calling AI Service for: generate embedding');
  const response = await axios.post<EmbeddingApiResponse>(`${AI_SERVICE_BASE_URL}/embeddings`, { text });
  const embedding = response.data?.embedding;

  if (!Array.isArray(embedding) || embedding.length === 0) {
    throw new Error('AI service returned an invalid embedding payload');
  }

  return embedding;
};

const requestAiHealthScore = async (
  title: string,
  ingredients: string[],
  instructions: string[],
): Promise<number> => {
  logger.info(`Requesting AI health score for: ${title}`);

  try {
    const response = await axios.post<HealthScoreApiResponse>(
      `${AI_SERVICE_BASE_URL}/analyze-health-score`,
      {
        title,
        ingredients,
        instructions,
      },
    );

    const score = response.data?.health_score;
    if (typeof score !== 'number' || Number.isNaN(score)) {
      throw new Error('AI service returned an invalid health score payload');
    }

    return Math.max(0, Math.min(100, Math.round(score)));
  } catch (error: any) {
    logger.warn(
      `AI health score unavailable for "${title}". Falling back to default score 50. Reason: ${error?.message ?? 'Unknown error'}`,
    );
    return 50;
  }
};

const saveRecipeEmbedding = async (recipeId: string, embedding: number[]): Promise<void> => {
  const vector = toVectorLiteral(embedding);

  await prisma.$executeRaw`
    UPDATE "Recipe"
    SET "embedding" = CAST(${vector} AS vector)
    WHERE "id" = ${recipeId}
  `;
};

const mapRecipeToDTO = (recipe: any): RecipeDTO => ({
  id: recipe.id,
  title: recipe.title,
  instructions: Array.isArray(recipe.instructions) ? recipe.instructions : [],
  healthScore: recipe.healthScore,
  imageUrl: recipe.imageUrl ?? DEFAULT_RECIPE_IMAGE_URL,
  authorId: recipe.authorId,
  ingredients:
    recipe.ingredients?.map((ri: any) => ({
      name: getIngredientDisplayName(ri.ingredient),
      nameHe: ri.ingredient.nameHe ?? null,
      amount:
        typeof ri.amount === 'string' && ri.amount.trim().length > 0
          ? ri.amount.trim()
          : undefined,
    })) ?? [],
  folderId: recipe.folderId ?? null,
  recipeBy: recipe.recipeBy ?? null,
});

const normalizeIngredients = (
  ingredients: { name: string; amount?: string }[],
): NormalizedIngredient[] => {
  const byName = new Map<string, NormalizedIngredient>();

  for (const ingredient of ingredients) {
    const normalizedName = ingredient.name.toLowerCase().trim();
    if (!normalizedName) {
      continue;
    }

    const normalizedAmount = ingredient.amount?.trim();
    const existing = byName.get(normalizedName);

    if (!existing) {
      byName.set(normalizedName, {
        name: normalizedName,
        amount: normalizedAmount && normalizedAmount.length > 0 ? normalizedAmount : undefined,
      });
      continue;
    }

    if (!existing.amount && normalizedAmount && normalizedAmount.length > 0) {
      existing.amount = normalizedAmount;
    }
  }

  return Array.from(byName.values());
};

const getAiServiceErrorMessage = (error: unknown): string => {
  if (axios.isAxiosError(error)) {
    const detail = error.response?.data?.detail;
    if (typeof detail === 'string' && detail.trim().length > 0) {
      return detail;
    }

    const errorMessage = error.response?.data?.error;
    if (typeof errorMessage === 'string' && errorMessage.trim().length > 0) {
      return errorMessage;
    }

    if (typeof error.message === 'string' && error.message.trim().length > 0) {
      return error.message;
    }
  }

  if (error instanceof Error && error.message.trim().length > 0) {
    return error.message;
  }

  return 'Failed to create recipe from image';
};

export const generateRecipeFromImage = async (filePath: string, mimeType: string) => {
  try {
    const imageBytes = await readFile(resolve(filePath));
    const imageBase64 = imageBytes.toString('base64');

    logger.info('Calling AI Service for: generate recipe from image');
    const response = await axios.post(
      `${AI_SERVICE_BASE_URL}/generate-recipe-from-image`,
      {
        image_base64: imageBase64,
        mime_type: mimeType,
      },
      {
        headers: {
          'Content-Type': 'application/json',
        },
        timeout: 90000,
      },
    );

    return response.data;
  } catch (error) {
    const statusCode = axios.isAxiosError(error)
      ? (error.response?.status ?? 500)
      : 500;
    const userFacingStatus = statusCode >= 400 && statusCode < 500 ? statusCode : 500;
    throw new AppError(userFacingStatus, getAiServiceErrorMessage(error));
  }
};

const resolveUniqueRecipeIngredients = async (
  normalizedIngredients: NormalizedIngredient[],
): Promise<Array<{ ingredientId: string; amount?: string }>> => {
  const ingredientNames = normalizedIngredients.map((ingredient) => ingredient.name);
  const resolvedIngredientsMap = await ensureIngredients(ingredientNames);
  const uniqueIngredients: Array<{ ingredientId: string; amount?: string }> = [];
  const seenIngredientIds = new Set<string>();

  for (const ingredient of normalizedIngredients) {
    const resolved = resolvedIngredientsMap.get(ingredient.name);
    if (!resolved || seenIngredientIds.has(resolved.id)) {
      continue;
    }
    seenIngredientIds.add(resolved.id);
    uniqueIngredients.push({
      ingredientId: resolved.id,
      amount: ingredient.amount,
    });
  }

  return uniqueIngredients;
};

export const createRecipe = async ({
  authId,
  title,
  instructions,
  ingredients,
  healthScore: clientHealthScore,
  folderId,
  recipeBy,
  file,
}: RecipeInput): Promise<RecipeDTO> => {
  const imageUrl = file ? await uploadImage(file) : DEFAULT_RECIPE_IMAGE_URL;

  const normalizedIngredients = normalizeIngredients(ingredients);
  const ingredientNames = normalizedIngredients.map((ingredient) => ingredient.name);
  const healthScore =
    typeof clientHealthScore === 'number'
      ? Math.max(0, Math.min(100, Math.round(clientHealthScore)))
      : await requestAiHealthScore(title, ingredientNames, instructions);

  if (typeof clientHealthScore === 'number') {
    logger.info(`Using client-provided health score ${healthScore} for "${title}"`);
  }

  let resolvedRecipeBy = recipeBy;
  if (!resolvedRecipeBy || resolvedRecipeBy.trim() === '') {
    const user = await prisma.user.findUnique({
      where: { authId },
      select: { displayName: true, fullName: true, email: true },
    });
    resolvedRecipeBy = user?.displayName ?? user?.fullName ?? user?.email ?? 'User';
  }

  const uniqueRecipeIngredients = await resolveUniqueRecipeIngredients(normalizedIngredients);

  const createData: any = {
    title,
    instructions,
    healthScore,
    folder: folderId ? { connect: { id: folderId } } : undefined,
    recipeBy: resolvedRecipeBy,
    author: {
      connectOrCreate: {
        where: { authId },
        create: {
          authId,
        },
      },
    },
    ingredients: {
      create: uniqueRecipeIngredients.map((item) => ({
        amount: item.amount,
        ingredient: {
          connect: { id: item.ingredientId },
        },
      })),
    },
    imageUrl,
  };

  const createdRecipe = await prisma.recipe.create({
    data: createData,
    include: {
      ingredients: {
        include: {
          ingredient: true,
        },
      },
    },
  });

  try {
    const embeddingText = buildRecipeEmbeddingText(title, ingredientNames, instructions, resolvedRecipeBy);
    const embedding = await generateEmbedding(embeddingText);
    await saveRecipeEmbedding(createdRecipe.id, embedding);
  } catch (embeddingError) {
    console.warn('Recipe created but embedding generation failed', embeddingError);
  }

  return mapRecipeToDTO(createdRecipe);
};

export const searchRecipes = async (authId: string, query: string): Promise<RecipeDTO[]> => {
  const user = await prisma.user.findUnique({
    where: { authId },
    select: { id: true },
  });

  if (!user) {
    return [];
  }

  const embedding = await generateEmbedding(query);
  const vector = toVectorLiteral(embedding);

  const searchResults = await prisma.$queryRaw<Array<{ id: string; distance: number }>>`
    SELECT "id", ("embedding" <=> CAST(${vector} AS vector)) AS "distance"
    FROM "Recipe"
    WHERE "embedding" IS NOT NULL
      AND "authorId" = ${user.id}
      AND ("embedding" <=> CAST(${vector} AS vector)) <= ${SEARCH_MAX_DISTANCE}
    ORDER BY "embedding" <=> CAST(${vector} AS vector)
    LIMIT 5
  `;

  logger.info(`Calling AI Service for: semantic search embedding for query "${query}"`);

  const recipeIds = searchResults.map((result) => result.id);

  if (recipeIds.length === 0) {
    return [];
  }

  const recipes = await prisma.recipe.findMany({
    where: {
      id: {
        in: recipeIds,
      },
    },
    include: {
      ingredients: {
        include: {
          ingredient: true,
        },
      },
    },
  });

  const recipeById = new Map(recipes.map((recipe) => [recipe.id, recipe]));
  const orderedRecipes = recipeIds
    .map((id) => recipeById.get(id))
    .filter((recipe): recipe is NonNullable<typeof recipe> => Boolean(recipe));

  return orderedRecipes.map(mapRecipeToDTO);
};

export const searchIngredients = async (query: string): Promise<IngredientSuggestionDTO[]> => {
  const ingredients = await prisma.ingredient.findMany({
    where: {
      OR: [
        {
          name: {
            contains: query,
            mode: 'insensitive',
          },
        },
        {
          nameHe: {
            contains: query,
          },
        },
      ],
    },
    orderBy: [
      { name: 'asc' },
      { nameHe: 'asc' },
    ],
    select: {
      name: true,
      nameHe: true,
    },
    take: 10,
  });

  return ingredients.map((ingredient) => ({
    name: getIngredientDisplayName(ingredient),
    nameHe: ingredient.nameHe ?? null,
  }));
};

export const getRecipes = async (authId: string): Promise<RecipeDTO[]> => {
  const user = await prisma.user.findUnique({
    where: { authId },
    include: {
      recipes: {
        include: {
          ingredients: {
            include: {
              ingredient: true,
            },
          },
        },
        orderBy: {
          updatedAt: 'desc',
        },
      },
    },
  });

  if (!user) {
    return [];
  }

  return user.recipes.map(mapRecipeToDTO);
};

export const getRecipeById = async (id: string): Promise<RecipeDTO> => {
  // Any authenticated user may read a recipe by id (e.g. community chat shared
  // recipes). Mutations remain restricted to the author in update/delete.
  const recipe = await prisma.recipe.findFirst({
    where: {
      id,
    },
    include: {
      ingredients: {
        include: {
          ingredient: true,
        },
      },
    },
  });

  if (!recipe) {
    throw new AppError(404, 'Recipe not found');
  }

  return mapRecipeToDTO(recipe);
};

export const updateRecipe = async (
  id: string,
  {
    authId,
    title,
    instructions,
    ingredients,
    healthScore: clientHealthScore,
    folderId,
    recipeBy,
    file,
    removeImage,
  }: RecipeInput,
): Promise<RecipeDTO> => {
  const existingRecipe = await prisma.recipe.findFirst({
    where: {
      id,
      author: {
        authId,
      },
    },
    select: {
      id: true,
      imageUrl: true,
    },
  });

  if (!existingRecipe) {
    throw new AppError(404, 'Recipe not found');
  }

  const normalizedIngredients = normalizeIngredients(ingredients);
  const ingredientNames = normalizedIngredients.map((ingredient) => ingredient.name);
  const healthScore =
    typeof clientHealthScore === 'number'
      ? Math.max(0, Math.min(100, Math.round(clientHealthScore)))
      : await requestAiHealthScore(title, ingredientNames, instructions);

  if (typeof clientHealthScore === 'number') {
    logger.info(`Using client-provided health score ${healthScore} for recipe update "${title}"`);
  }

  const previousImageUrl = existingRecipe.imageUrl ?? null;
  const imageUrl = file
    ? await uploadImage(file)
    : removeImage
      ? DEFAULT_RECIPE_IMAGE_URL
      : existingRecipe.imageUrl ?? DEFAULT_RECIPE_IMAGE_URL;

  const uniqueRecipeIngredients = await resolveUniqueRecipeIngredients(normalizedIngredients);

  const updatedRecipe = await prisma.recipe.update({
    where: {
      id: existingRecipe.id,
    },
    data: {
      title,
      instructions,
      healthScore,
      imageUrl,
      folder: folderId !== undefined ? (folderId ? { connect: { id: folderId } } : { disconnect: true }) : undefined,
      recipeBy: recipeBy !== undefined ? (recipeBy || null) : undefined,
      ingredients: {
        deleteMany: {},
        create: uniqueRecipeIngredients.map((item) => ({
          amount: item.amount,
          ingredient: {
            connect: { id: item.ingredientId },
          },
        })),
      },
    },
    include: {
      ingredients: {
        include: {
          ingredient: true,
        },
      },
    },
  });

  try {
    const embeddingText = buildRecipeEmbeddingText(title, ingredientNames, instructions, updatedRecipe.recipeBy);
    const embedding = await generateEmbedding(embeddingText);
    await saveRecipeEmbedding(updatedRecipe.id, embedding);
  } catch (embeddingError) {
    console.warn('Recipe updated but embedding generation failed', embeddingError);
  }

  const shouldDeletePreviousImage =
    !!previousImageUrl
    && previousImageUrl !== DEFAULT_RECIPE_IMAGE_URL
    && (Boolean(file) || removeImage === true);

  if (shouldDeletePreviousImage) {
    try {
      await deleteImageByPublicUrl(previousImageUrl);
    } catch (deleteImageError: any) {
      logger.warn(`Recipe updated but old image cleanup failed: ${deleteImageError?.message ?? 'Unknown error'}`);
    }
  }

  return mapRecipeToDTO(updatedRecipe);
};

export const deleteRecipe = async (authId: string, id: string): Promise<void> => {
  const existingRecipe = await prisma.recipe.findFirst({
    where: {
      id,
      author: {
        authId,
      },
    },
    select: {
      id: true,
      imageUrl: true,
    },
  });

  if (!existingRecipe) {
    throw new AppError(404, 'Recipe not found');
  }

  await prisma.$transaction([
    prisma.recipeIngredient.deleteMany({
      where: {
        recipeId: existingRecipe.id,
      },
    }),
    prisma.recipe.delete({
      where: {
        id: existingRecipe.id,
      },
    }),
  ]);

  if (existingRecipe.imageUrl && existingRecipe.imageUrl !== DEFAULT_RECIPE_IMAGE_URL) {
    try {
      await deleteImageByPublicUrl(existingRecipe.imageUrl);
    } catch (deleteImageError: any) {
      logger.warn(`Recipe deleted but image cleanup failed: ${deleteImageError?.message ?? 'Unknown error'}`);
    }
  }
};

export const moveRecipe = async (
  authId: string,
  id: string,
  folderId?: string | null,
): Promise<RecipeDTO> => {
  const existingRecipe = await prisma.recipe.findFirst({
    where: {
      id,
      author: {
        authId,
      },
    },
    select: {
      id: true,
    },
  });

  if (!existingRecipe) {
    throw new AppError(404, 'Recipe not found');
  }

  if (folderId) {
    const user = await prisma.user.findUnique({
      where: { authId },
      select: { id: true },
    });
    if (!user) {
      throw new AppError(404, 'User not found');
    }
    const folder = await prisma.folder.findFirst({
      where: {
        id: folderId,
        userId: user.id,
      },
    });
    if (!folder) {
      throw new AppError(404, 'Target folder not found');
    }
  }

  const updatedRecipe = await prisma.recipe.update({
    where: {
      id: existingRecipe.id,
    },
    data: {
      folder: folderId ? { connect: { id: folderId } } : { disconnect: true },
    },
    include: {
      ingredients: {
        include: {
          ingredient: true,
        },
      },
    },
  });

  return mapRecipeToDTO(updatedRecipe);
};
