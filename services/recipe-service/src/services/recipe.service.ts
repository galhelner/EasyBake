import { readFile } from 'fs/promises';
import axios from 'axios';
import { resolve } from 'path';
import prisma from '../lib/prismaClient';
import {
  containsHebrew,
  ensureIngredients,
  getIngredientDisplayName,
  normalizeIngredientName,
  type TranslatedIngredientPair,
} from '../lib/dbHelpers';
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
  amountHe?: string | null;
}

export interface IngredientSuggestionDTO {
  name: string;
  nameHe?: string | null;
}

export interface RecipeDTO {
  id: string;
  title: string;
  titleHe?: string | null;
  instructions: string[];
  instructionsHe?: string[];
  healthScore: number;
  imageUrl: string;
  authorId: string;
  ingredients: IngredientDTO[];
  folderId?: string | null;
  recipeBy?: string | null;
}

interface AiTranslatedRecipePayload {
  title: string;
  instructions: string[];
  ingredients: Array<{ name: string; amount?: string | null }>;
  healthScore?: number;
}

interface TranslateRecipeApiResponse {
  en?: AiTranslatedRecipePayload;
  he?: AiTranslatedRecipePayload;
}

interface BilingualRecipeContent {
  title: string;
  titleHe: string | null;
  instructions: string[];
  instructionsHe: string[];
  preTranslatedByInputName: Map<string, TranslatedIngredientPair>;
  amountByInputName: Map<string, string | undefined>;
  amountHeByInputName: Map<string, string | undefined>;
}

export interface RecipeInput {
  authId: string;
  title: string;
  instructions: string[];
  ingredients: { name: string; amount?: string }[];
  healthScore?: number;
  folderId?: string | null;
  recipeBy?: string;
  generateMissingInstructions?: boolean;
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
  titleHe?: string | null,
  instructionsHe?: string[],
): string => {
  const sections = [
    `Title: ${title}`,
    ...(titleHe ? [`Hebrew Title: ${titleHe}`] : []),
    `Ingredients: ${ingredientNames.join(', ')}`,
    `Instructions: ${instructions.join(' ')}`,
    ...(instructionsHe && instructionsHe.length > 0 ? [`Hebrew Instructions: ${instructionsHe.join(' ')}`] : []),
    ...(recipeBy ? [`Created by: ${recipeBy}`] : []),
  ];
  return sections.join('\n');
};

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
  titleHe: recipe.titleHe ?? null,
  instructions: Array.isArray(recipe.instructions) ? recipe.instructions : [],
  instructionsHe: Array.isArray(recipe.instructionsHe) ? recipe.instructionsHe : [],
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
      amountHe:
        typeof ri.amountHe === 'string' && ri.amountHe.trim().length > 0
          ? ri.amountHe.trim()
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

const buildFallbackBilingualContent = (
  title: string,
  instructions: string[],
  normalizedIngredients: NormalizedIngredient[],
): BilingualRecipeContent => {
  const amountByInputName = new Map<string, string | undefined>();
  const amountHeByInputName = new Map<string, string | undefined>();
  for (const item of normalizedIngredients) {
    amountByInputName.set(item.name, item.amount);
    if (item.amount && containsHebrew(item.amount)) {
      amountHeByInputName.set(item.name, item.amount);
    }
  }

  return {
    title,
    titleHe: containsHebrew(title) ? title : null,
    instructions,
    instructionsHe: instructions.some(containsHebrew) ? instructions : [],
    preTranslatedByInputName: new Map(),
    amountByInputName,
    amountHeByInputName,
  };
};

const translateRecipeBilingual = async (
  title: string,
  instructions: string[],
  normalizedIngredients: NormalizedIngredient[],
  healthScore: number,
  generateMissingInstructions = false,
): Promise<BilingualRecipeContent> => {
  const fallback = buildFallbackBilingualContent(title, instructions, normalizedIngredients);

  try {
    const response = await axios.post<TranslateRecipeApiResponse>(
      `${AI_SERVICE_BASE_URL}/translate-recipe`,
      {
        title,
        instructions,
        ingredients: normalizedIngredients.map((item) => ({
          name: item.name,
          amount: item.amount ?? null,
        })),
        healthScore,
        generate_missing_instructions: generateMissingInstructions,
      },
      { timeout: 15000 },
    );

    const en = response.data?.en;
    const he = response.data?.he;
    if (
      !en?.title?.trim()
      || !he?.title?.trim()
      || !Array.isArray(en.ingredients)
      || !Array.isArray(he.ingredients)
      || en.ingredients.length !== normalizedIngredients.length
      || he.ingredients.length !== normalizedIngredients.length
    ) {
      return fallback;
    }

    const preTranslatedByInputName = new Map<string, TranslatedIngredientPair>();
    const amountByInputName = new Map<string, string | undefined>();
    const amountHeByInputName = new Map<string, string | undefined>();

    for (let i = 0; i < normalizedIngredients.length; i += 1) {
      const input = normalizedIngredients[i];
      const enName = normalizeIngredientName(en.ingredients[i]?.name ?? '');
      const heName = (he.ingredients[i]?.name ?? '').trim();
      if (enName && heName) {
        preTranslatedByInputName.set(input.name, { name: enName, nameHe: heName });
      }

      const enAmount = en.ingredients[i]?.amount?.trim();
      const heAmount = he.ingredients[i]?.amount?.trim();
      amountByInputName.set(input.name, enAmount || input.amount);
      amountHeByInputName.set(input.name, heAmount || undefined);
    }

    const keepEmptyInstructions =
      !generateMissingInstructions && instructions.every((step) => !step.trim());

    return {
      title: en.title.trim(),
      titleHe: he.title.trim(),
      instructions: keepEmptyInstructions
        ? []
        : Array.isArray(en.instructions) && en.instructions.length > 0
          ? en.instructions.map((s) => s.trim()).filter(Boolean)
          : instructions,
      instructionsHe: keepEmptyInstructions
        ? []
        : Array.isArray(he.instructions) && he.instructions.length > 0
          ? he.instructions.map((s) => s.trim()).filter(Boolean)
          : [],
      preTranslatedByInputName,
      amountByInputName,
      amountHeByInputName,
    };
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Unknown error';
    logger.warn(`Recipe bilingual translation unavailable for "${title}": ${message}`);
    return fallback;
  }
};

const resolveUniqueRecipeIngredients = async (
  normalizedIngredients: NormalizedIngredient[],
  preTranslatedByInputName?: Map<string, TranslatedIngredientPair>,
  amountByInputName?: Map<string, string | undefined>,
  amountHeByInputName?: Map<string, string | undefined>,
): Promise<Array<{ ingredientId: string; amount?: string; amountHe?: string }>> => {
  const ingredientNames = normalizedIngredients.map((ingredient) => ingredient.name);
  const resolvedIngredientsMap = await ensureIngredients(ingredientNames, preTranslatedByInputName);
  const uniqueIngredients: Array<{ ingredientId: string; amount?: string; amountHe?: string }> = [];
  const seenIngredientIds = new Set<string>();

  for (const ingredient of normalizedIngredients) {
    const resolved = resolvedIngredientsMap.get(ingredient.name);
    if (!resolved || seenIngredientIds.has(resolved.id)) {
      continue;
    }
    seenIngredientIds.add(resolved.id);
    uniqueIngredients.push({
      ingredientId: resolved.id,
      amount: amountByInputName?.get(ingredient.name) ?? ingredient.amount,
      amountHe: amountHeByInputName?.get(ingredient.name),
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
  generateMissingInstructions = false,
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

  const bilingual = await translateRecipeBilingual(
    title,
    instructions,
    normalizedIngredients,
    healthScore,
    generateMissingInstructions,
  );

  const uniqueRecipeIngredients = await resolveUniqueRecipeIngredients(
    normalizedIngredients,
    bilingual.preTranslatedByInputName,
    bilingual.amountByInputName,
    bilingual.amountHeByInputName,
  );

  const createData: any = {
    title: bilingual.title,
    titleHe: bilingual.titleHe,
    instructions: bilingual.instructions,
    instructionsHe: bilingual.instructionsHe,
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
        amountHe: item.amountHe,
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
    const embeddingText = buildRecipeEmbeddingText(
      bilingual.title,
      ingredientNames,
      bilingual.instructions,
      resolvedRecipeBy,
      bilingual.titleHe,
      bilingual.instructionsHe,
    );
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

const stringArraysMatch = (a: string[], b: string[]): boolean =>
  a.length === b.length && a.every((item, idx) => item.trim() === (b[idx] ?? '').trim());

const didRecipeContentChange = (
  existingRecipe: {
    title: string;
    titleHe: string | null;
    instructions: string[];
    instructionsHe: string[];
    ingredients: Array<{
      amount: string | null;
      amountHe: string | null;
      ingredient: { name: string | null; nameHe: string | null };
    }>;
  },
  title: string,
  instructions: string[],
  normalizedIngredients: NormalizedIngredient[],
): boolean => {
  const trimmedTitle = title.trim();
  const titleMatches =
    trimmedTitle === existingRecipe.title.trim()
    || (Boolean(existingRecipe.titleHe) && trimmedTitle === existingRecipe.titleHe?.trim());
  if (!titleMatches) {
    return true;
  }

  const instructionsMatch =
    stringArraysMatch(instructions, existingRecipe.instructions)
    || (existingRecipe.instructionsHe.length > 0
      && stringArraysMatch(instructions, existingRecipe.instructionsHe));
  if (!instructionsMatch) {
    return true;
  }

  if (normalizedIngredients.length !== existingRecipe.ingredients.length) {
    return true;
  }

  for (const incoming of normalizedIngredients) {
    const matched = existingRecipe.ingredients.find((existingItem) => {
      const enName = existingItem.ingredient.name?.trim().toLowerCase();
      const heName = existingItem.ingredient.nameHe?.trim().toLowerCase();
      return incoming.name === enName || incoming.name === heName;
    });
    if (!matched) {
      return true;
    }

    const incomingAmount = (incoming.amount ?? '').trim();
    const existingAmount = (matched.amount ?? '').trim();
    const existingAmountHe = (matched.amountHe ?? '').trim();
    if (incomingAmount !== existingAmount && incomingAmount !== existingAmountHe) {
      return true;
    }
  }

  return false;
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
    generateMissingInstructions = false,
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
      title: true,
      titleHe: true,
      instructions: true,
      instructionsHe: true,
      imageUrl: true,
      ingredients: {
        select: {
          ingredientId: true,
          amount: true,
          amountHe: true,
          ingredient: {
            select: {
              name: true,
              nameHe: true,
            },
          },
        },
      },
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

  const contentChanged = didRecipeContentChange(
    existingRecipe,
    title,
    instructions,
    normalizedIngredients,
  );

  let nextTitle = existingRecipe.title;
  let nextTitleHe = existingRecipe.titleHe;
  let nextInstructions = existingRecipe.instructions;
  let nextInstructionsHe = existingRecipe.instructionsHe;
  let uniqueRecipeIngredients: Array<{ ingredientId: string; amount?: string; amountHe?: string }>;

  if (contentChanged || !existingRecipe.titleHe || (generateMissingInstructions && instructions.length === 0)) {
    const bilingual = await translateRecipeBilingual(
      title,
      instructions,
      normalizedIngredients,
      healthScore,
      generateMissingInstructions,
    );
    nextTitle = bilingual.title;
    nextTitleHe = bilingual.titleHe;
    nextInstructions = bilingual.instructions;
    nextInstructionsHe = bilingual.instructionsHe;
    uniqueRecipeIngredients = await resolveUniqueRecipeIngredients(
      normalizedIngredients,
      bilingual.preTranslatedByInputName,
      bilingual.amountByInputName,
      bilingual.amountHeByInputName,
    );
  } else {
    uniqueRecipeIngredients = existingRecipe.ingredients.map((item) => ({
      ingredientId: item.ingredientId,
      amount: item.amount ?? undefined,
      amountHe: item.amountHe ?? undefined,
    }));
  }

  const updatedRecipe = await prisma.recipe.update({
    where: {
      id: existingRecipe.id,
    },
    data: {
      title: nextTitle,
      titleHe: nextTitleHe,
      instructions: nextInstructions,
      instructionsHe: nextInstructionsHe,
      healthScore,
      imageUrl,
      folder: folderId !== undefined ? (folderId ? { connect: { id: folderId } } : { disconnect: true }) : undefined,
      recipeBy: recipeBy !== undefined ? (recipeBy || null) : undefined,
      ingredients: {
        deleteMany: {},
        create: uniqueRecipeIngredients.map((item) => ({
          amount: item.amount,
          amountHe: item.amountHe,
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
    const embeddingText = buildRecipeEmbeddingText(
      nextTitle,
      ingredientNames,
      nextInstructions,
      updatedRecipe.recipeBy,
      nextTitleHe,
      nextInstructionsHe,
    );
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
