import axios from 'axios';
import { Readable } from 'stream';
import { StringDecoder } from 'string_decoder';
import prisma from '../lib/prismaClient';
import logger from '../lib/logger';
import { ensureIngredient, ensureUser, getIngredientDisplayName } from '../lib/dbHelpers';
import { AppError } from '../utils/errors';

interface RecipeContextPayload {
  id: string;
  title: string;
  instructions: string[];
  ingredients: Array<{
    amount?: string | null;
    ingredient: {
      name: string;
    };
  }>;
}

export interface StreamChatInput {
  authId: string;
  authorizationHeader: string;
  prompt: string;
  pageContext: 'home' | 'recipe_detail';
  sessionId: string;
  recipeId?: string;
}

export interface ChatStreamSession {
  upstreamStream: Readable;
  handleChunk: (chunk: Buffer) => Promise<void>;
  saveAnswer: () => Promise<void>;
}

const AI_SERVICE_URL_RAW = (process.env.AI_SERVICE_URL ?? 'http://127.0.0.1:8000').replace(/\/$/, '');
const AI_SERVICE_BASE_URL = AI_SERVICE_URL_RAW.replace(/\/api$/i, '');
const AI_SERVICE_API_BASE_URL = `${AI_SERVICE_BASE_URL}/api`;

const buildRecipeContext = (recipe: RecipeContextPayload): string => {
  const ingredients = recipe.ingredients.length
    ? recipe.ingredients
      .map(({ ingredient, amount }) => {
        const normalizedAmount = typeof amount === 'string' ? amount.trim() : '';
        return normalizedAmount ? `- ${ingredient.name} (${normalizedAmount})` : `- ${ingredient.name}`;
      })
      .join('\n')
    : '- No ingredients listed';

  const instructions = recipe.instructions.length
    ? recipe.instructions.map((step, index) => `${index + 1}. ${step}`).join('\n')
    : '- No instruction steps listed';

  return [
    `Recipe title: ${recipe.title}`,
    'Ingredients:',
    ingredients,
    'Instructions:',
    instructions,
  ].join('\n');
};

const loadRecipeContext = async (authId: string, recipeId: string): Promise<string | null> => {
  const recipe = await prisma.recipe.findFirst({
    where: {
      id: recipeId,
      author: {
        authId,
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

  if (!recipe) {
    return null;
  }

  return buildRecipeContext(recipe as RecipeContextPayload);
};

export const getAxiosErrorMessage = (error: unknown): string => {
  if (axios.isAxiosError(error)) {
    const data = error.response?.data;

    if (typeof data === 'string' && data.trim().length > 0) {
      return data;
    }

    if (data && typeof data === 'object' && 'detail' in data) {
      const detail = (data as { detail?: unknown }).detail;
      if (typeof detail === 'string' && detail.trim().length > 0) {
        return detail;
      }
    }

    return error.message;
  }

  if (error instanceof Error) {
    return error.message;
  }

  return 'Unknown error';
};

export const getAxiosStatusCode = (error: unknown, fallbackStatus = 500): number => {
  if (axios.isAxiosError(error) && error.response?.status) {
    return error.response.status;
  }

  return fallbackStatus;
};

const getFriendlyAiErrorMessage = (rawMessage: string): string => {
  const normalized = rawMessage.toLowerCase();
  const isRateLimited =
    normalized.includes('resource_exhausted')
    || normalized.includes('quota')
    || normalized.includes('rate limit')
    || normalized.includes('429');

  if (isRateLimited) {
    return 'Rate limit reached, please try again shortly.';
  }

  return 'AI service is temporarily unavailable. Please try again.';
};

export const getUserFacingAxiosErrorMessage = (error: unknown): string => {
  const rawMessage = getAxiosErrorMessage(error);
  return getFriendlyAiErrorMessage(rawMessage);
};

export const logAxiosFailure = (label: string, error: unknown): void => {
  logger.error(
    `${label} | status=${getAxiosStatusCode(error)} | detail=${getAxiosErrorMessage(error)}`,
  );
};

export const initiateChatStream = async ({
  authId,
  authorizationHeader,
  prompt,
  pageContext,
  sessionId,
  recipeId,
}: StreamChatInput): Promise<ChatStreamSession> => {
  let recipeContext: string | null = null;
  if (pageContext === 'recipe_detail' && recipeId) {
    try {
      recipeContext = await loadRecipeContext(authId, recipeId);
    } catch (error) {
      console.error('Failed to load recipe context', { recipeId, error });
      throw new AppError(500, 'Failed to load recipe context');
    }

    if (!recipeContext) {
      throw new AppError(404, 'Recipe not found');
    }
  }

  const user = await ensureUser(authId);

  const isRecipeDetail = pageContext === 'recipe_detail' && typeof recipeId === 'string' && recipeId.trim().length > 0;
  const currentRecipeId = isRecipeDetail ? recipeId.trim() : null;

  // 1. Fetch the last 10 messages (5 Q&As) to send to AI Agent as context (matching the current context)
  const historyMessages = await prisma.chefChatMessage.findMany({
    where: {
      userId: user.id,
      recipeId: currentRecipeId,
    },
    orderBy: { createdAt: 'desc' },
    take: 10,
  });

  const formattedHistory = historyMessages.reverse().map((msg) => ({
    role: msg.isAi ? 'model' : 'user',
    content: msg.content,
  }));

  // 2. Save the current user prompt to DB linked to context
  await prisma.chefChatMessage.create({
    data: {
      userId: user.id,
      content: prompt,
      isAi: false,
      recipeId: currentRecipeId,
    },
  });

  logger.info('Forwarding chat request to unified AI Agent');

  const aiResponse = await axios.post(
    `${AI_SERVICE_API_BASE_URL}/agent/chat`,
    {
      prompt,
      page_context: pageContext,
      session_id: sessionId,
      recipe_context: recipeContext,
      recipe_id: recipeId,
      history: formattedHistory,
    },
    {
      headers: {
        'Content-Type': 'application/json',
        'Authorization': authorizationHeader,
        'X-App-Secret': process.env.INTERNAL_APP_SECRET || '',
      },
      responseType: 'stream',
      timeout: 0,
    },
  );

  const upstreamStream = aiResponse.data as Readable;
  const decoder = new StringDecoder('utf-8');
  let accumulatedAnswer = '';
  let streamBuffer = '';
  const pendingAttachments: Array<{
    messageType: string;
    metadata: Record<string, unknown>;
    fallbackContent: string;
  }> = [];

  const handleChunk = async (chunk: Buffer): Promise<void> => {
    streamBuffer += decoder.write(chunk);
    let lineEnd;
    while ((lineEnd = streamBuffer.indexOf('\n')) !== -1) {
      const line = streamBuffer.slice(0, lineEnd).trim();
      streamBuffer = streamBuffer.slice(lineEnd + 1);
      if (line.startsWith('data:')) {
        const dataStr = line.slice(5).trim();
        if (dataStr === '[DONE]') {
          continue;
        }
        try {
          const parsedChunk = JSON.parse(dataStr);
          if (parsedChunk.type === 'text' && typeof parsedChunk.delta === 'string') {
            accumulatedAnswer += parsedChunk.delta;
          } else if (parsedChunk.type === 'recipeCreated' && parsedChunk.recipe) {
            pendingAttachments.push({
              messageType: 'recipePreview',
              metadata: parsedChunk.recipe,
              fallbackContent: '',
            });
          } else if (parsedChunk.type === 'searchResults' && Array.isArray(parsedChunk.recipes)) {
            pendingAttachments.push({
              messageType: 'searchResults',
              metadata: { recipes: parsedChunk.recipes },
              fallbackContent: '',
            });
          } else if (parsedChunk.type === 'shoppingListAdded' && Array.isArray(parsedChunk.items)) {
            pendingAttachments.push({
              messageType: 'shoppingListAdded',
              metadata: { items: parsedChunk.items },
              fallbackContent: '',
            });
          } else if (parsedChunk.type === 'metadata') {
            const swaps = parsedChunk.suggested_swaps ||
              parsedChunk.healthier_swaps ||
              parsedChunk.substitutions ||
              parsedChunk.swaps;
            if (Array.isArray(swaps) && swaps.length > 0) {
              pendingAttachments.push({
                messageType: 'swapSummary',
                metadata: { swaps },
                fallbackContent: '',
              });
            }
          }
        } catch {
          // Ignore incomplete lines
        }
      }
    }
  };

  let saved = false;
  const saveAnswer = async (): Promise<void> => {
    if (saved) return;
    saved = true;
    const cleanAnswer = accumulatedAnswer.trim();
    try {
      if (pendingAttachments.length > 0) {
        for (let i = 0; i < pendingAttachments.length; i += 1) {
          const attachment = pendingAttachments[i];
          await prisma.chefChatMessage.create({
            data: {
              userId: user.id,
              content: i === 0 ? cleanAnswer : attachment.fallbackContent,
              isAi: true,
              messageType: attachment.messageType,
              metadata: attachment.metadata as any,
              recipeId: currentRecipeId,
            },
          });
        }
      } else if (cleanAnswer) {
        await prisma.chefChatMessage.create({
          data: {
            userId: user.id,
            content: cleanAnswer,
            isAi: true,
            recipeId: currentRecipeId,
          },
        });
      }
    } catch (err) {
      logger.error('Failed to save AI response:', err);
    }
  };

  return { upstreamStream, handleChunk, saveAnswer };
};

export const getChatHistory = async (
  authId: string,
  pageContext?: unknown,
  recipeId?: unknown,
) => {
  const user = await ensureUser(authId);

  const isRecipeDetail = pageContext === 'recipe_detail' && typeof recipeId === 'string' && recipeId.trim().length > 0;
  const currentRecipeId = isRecipeDetail ? recipeId.trim() : null;

  const history = await prisma.chefChatMessage.findMany({
    where: {
      userId: user.id,
      recipeId: currentRecipeId,
    },
    orderBy: {
      createdAt: 'desc',
    },
    take: 20,
  });

  return history.reverse();
};

export const clearChatHistory = async (
  authId: string,
  pageContext?: unknown,
  recipeId?: unknown,
): Promise<void> => {
  const user = await ensureUser(authId);

  const isRecipeDetail = pageContext === 'recipe_detail' && typeof recipeId === 'string' && recipeId.trim().length > 0;
  const currentRecipeId = isRecipeDetail ? recipeId.trim() : null;

  await prisma.chefChatMessage.deleteMany({
    where: {
      userId: user.id,
      recipeId: currentRecipeId,
    },
  });
};

export const internalSearchRecipes = async (authId: string, embedding: number[]) => {
  const user = await prisma.user.findUnique({
    where: { authId },
    select: { id: true },
  });

  if (!user) {
    return [];
  }

  const vectorLiteral = `[${embedding.map((v: number) => Number(v).toString()).join(',')}]`;

  const searchResults = await prisma.$queryRaw<Array<{ id: string; distance: number }>>`
    SELECT "id", ("embedding" <=> CAST(${vectorLiteral} AS vector)) AS "distance"
    FROM "Recipe"
    WHERE "embedding" IS NOT NULL
      AND "authorId" = ${user.id}
      AND ("embedding" <=> CAST(${vectorLiteral} AS vector)) <= 0.85
    ORDER BY "embedding" <=> CAST(${vectorLiteral} AS vector)
    LIMIT 10
  `;

  const recipeIds = searchResults.map((result) => result.id);
  let recipes: any[] = [];

  if (recipeIds.length > 0) {
    recipes = await prisma.recipe.findMany({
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
    recipes = recipeIds
      .map((id) => recipeById.get(id))
      .filter((recipe): recipe is NonNullable<typeof recipe> => Boolean(recipe));
  }

  return recipes.map((recipe) => ({
    id: recipe.id,
    title: recipe.title,
    titleHe: recipe.titleHe ?? null,
    healthScore: recipe.healthScore,
    imageUrl: recipe.imageUrl || 'https://images.unsplash.com/photo-1495521821757-a1efb6729352?w=300&h=200',
    ingredients: recipe.ingredients?.map((ri: any) => getIngredientDisplayName(ri.ingredient)) || [],
    recipeBy: recipe.recipeBy ?? null,
  }));
};

const addItemsToUserShoppingList = async (
  userId: string,
  items: Array<{ name: string; amount?: string | null }>,
): Promise<string[]> => {
  const addedItems: string[] = [];
  if (items.length === 0) {
    return addedItems;
  }

  const prismaAny = prisma as any;
  for (const item of items) {
    const normalizedName = item.name.trim().toLowerCase();
    if (!normalizedName) {
      continue;
    }

    const ingredient = await ensureIngredient(normalizedName);

    const existing = await prismaAny.shoppingListItem.findUnique({
      where: {
        userId_ingredientId: {
          userId,
          ingredientId: ingredient.id,
        },
      },
    });

    if (!existing) {
      await prismaAny.shoppingListItem.create({
        data: {
          userId,
          ingredientId: ingredient.id,
          checked: false,
          amount: item.amount || null,
        },
      });
    } else if (item.amount) {
      await prismaAny.shoppingListItem.update({
        where: { id: existing.id },
        data: { amount: item.amount },
      });
    }
    addedItems.push(item.amount ? `${item.amount} ${item.name}` : item.name);
  }

  return addedItems;
};

export const internalAddToShoppingList = async (
  authId: string,
  items: Array<string | { name: string; amount?: string | null }>,
): Promise<string[]> => {
  const user = await ensureUser(authId);
  const normalizedItems = items.map((item) =>
    typeof item === 'string'
      ? { name: item, amount: null }
      : { name: item.name, amount: item.amount || null },
  );

  return addItemsToUserShoppingList(user.id, normalizedItems);
};

export const internalAddRecipeToShoppingList = async (
  authId: string,
  recipeId?: string,
  recipeName?: string,
): Promise<string[]> => {
  let itemsToAdd: Array<{ name: string; amount: string | null }> = [];

  if (recipeId) {
    const recipe = await prisma.recipe.findFirst({
      where: {
        id: recipeId,
        author: { authId },
      },
      include: {
        ingredients: {
          include: {
            ingredient: true,
          },
        },
      },
    });
    if (recipe) {
      itemsToAdd = recipe.ingredients.map((ri) => ({
        name: getIngredientDisplayName(ri.ingredient),
        amount: ri.amount || null,
      }));
    }
  } else if (recipeName) {
    const recipe = await prisma.recipe.findFirst({
      where: {
        title: { contains: recipeName, mode: 'insensitive' },
        author: { authId },
      },
      include: {
        ingredients: {
          include: {
            ingredient: true,
          },
        },
      },
    });
    if (recipe) {
      itemsToAdd = recipe.ingredients.map((ri) => ({
        name: getIngredientDisplayName(ri.ingredient),
        amount: ri.amount || null,
      }));
    } else {
      throw new AppError(404, 'Recipe not found');
    }
  }

  const user = await ensureUser(authId);
  return addItemsToUserShoppingList(user.id, itemsToAdd);
};
