import axios from 'axios';
import prisma from '../lib/prismaClient';
import logger from '../lib/logger';
import { DEFAULT_RECIPE_IMAGE_URL } from './storage.service';
import type { IngredientDTO } from './recipe.service';

const AI_SERVICE_BASE_URL = (process.env.AI_SERVICE_URL ?? 'http://127.0.0.1:8000/api').replace(/\/$/, '');
const CHAT_SERVICE_BASE_URL = (process.env.CHAT_SERVICE_URL ?? 'http://127.0.0.1:4001').replace(/\/$/, '');
const RECIPE_OF_THE_DAY_TIMEZONE = process.env.RECIPE_OF_THE_DAY_TIMEZONE ?? 'UTC';
const SCHEDULER_CHECK_INTERVAL_MS = 15 * 60 * 1000;

export type SupportedLanguage = 'en' | 'he';

interface AiRecipeIngredient {
  name: string;
  amount?: string | null;
}

interface AiRecipePayload {
  title: string;
  ingredients: AiRecipeIngredient[];
  instructions: string[];
  health_score?: number;
  healthScore?: number;
}

interface AiRecipeOfTheDayResponse {
  recipe: AiRecipePayload;
  recipe_he?: AiRecipePayload;
  pierre_message: string;
  pierre_message_he?: string;
}

export interface RecipeOfTheDayDTO {
  id: string;
  date: string;
  title: string;
  instructions: string[];
  healthScore: number;
  imageUrl: string;
  ingredients: IngredientDTO[];
  recipeBy: string;
  pierreMessage: string;
}

interface StoredRecipeOfTheDayRecord {
  id: string;
  date: string;
  title: string;
  titleHe: string | null;
  instructions: string[];
  instructionsHe: string[];
  healthScore: number;
  imageUrl: string | null;
  ingredients: unknown;
  ingredientsHe: unknown;
  pierreMessage: string;
  pierreMessageHe: string | null;
  communityBroadcasted: boolean;
}

const inFlightByDate = new Map<string, Promise<StoredRecipeOfTheDayRecord>>();

export const getTodayDateString = (now: Date = new Date()): string => {
  try {
    return new Intl.DateTimeFormat('en-CA', {
      timeZone: RECIPE_OF_THE_DAY_TIMEZONE,
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    }).format(now);
  } catch {
    return now.toISOString().slice(0, 10);
  }
};

const parseStoredIngredients = (raw: unknown): IngredientDTO[] => {
  if (!Array.isArray(raw)) {
    return [];
  }

  return raw
    .filter((item): item is Record<string, unknown> => Boolean(item && typeof item === 'object'))
    .map((item) => ({
      name: typeof item.name === 'string' ? item.name : '',
      icon: typeof item.icon === 'string' ? item.icon : '',
      ...(typeof item.amount === 'string' && item.amount.trim().length > 0
        ? { amount: item.amount.trim() }
        : {}),
    }))
    .filter((item) => item.name.length > 0);
};

const toDto = (
  record: StoredRecipeOfTheDayRecord,
  lang: SupportedLanguage = 'en',
): RecipeOfTheDayDTO => {
  const useHebrew = lang === 'he' && Boolean(record.titleHe && record.titleHe.trim().length > 0);

  return {
    id: record.id,
    date: record.date,
    title: useHebrew ? (record.titleHe as string) : record.title,
    instructions: useHebrew && record.instructionsHe.length > 0
      ? record.instructionsHe
      : record.instructions,
    healthScore: record.healthScore,
    imageUrl: record.imageUrl || DEFAULT_RECIPE_IMAGE_URL,
    ingredients: parseStoredIngredients(
      useHebrew && record.ingredientsHe ? record.ingredientsHe : record.ingredients,
    ),
    recipeBy: 'Chef Pierre',
    pierreMessage: useHebrew && record.pierreMessageHe
      ? record.pierreMessageHe
      : record.pierreMessage,
  };
};

const enrichIngredientsWithIcons = async (
  rawIngredients: AiRecipeIngredient[],
): Promise<IngredientDTO[]> => {
  const names = rawIngredients
    .map((item) => item.name.trim())
    .filter(Boolean);

  if (names.length === 0) {
    return [];
  }

  const knownIngredients = await prisma.ingredient.findMany({
    where: {
      name: {
        in: names,
        mode: 'insensitive',
      },
    },
    select: {
      name: true,
      icon: true,
    },
  });

  const iconByName = new Map<string, string>(
    knownIngredients.map((ing) => [ing.name.toLowerCase(), ing.icon]),
  );

  return rawIngredients
    .map((item) => {
      const name = item.name.trim();
      const amount = typeof item.amount === 'string' ? item.amount.trim() : '';
      return {
        name,
        icon: iconByName.get(name.toLowerCase()) ?? '',
        ...(amount.length > 0 ? { amount } : {}),
      };
    })
    .filter((item) => item.name.length > 0);
};

const mapSimpleIngredients = (rawIngredients: AiRecipeIngredient[]): IngredientDTO[] =>
  rawIngredients
    .map((item) => {
      const name = item.name.trim();
      const amount = typeof item.amount === 'string' ? item.amount.trim() : '';
      return {
        name,
        icon: '',
        ...(amount.length > 0 ? { amount } : {}),
      };
    })
    .filter((item) => item.name.length > 0);

const broadcastToCommunityChat = async (record: StoredRecipeOfTheDayRecord): Promise<boolean> => {
  const secret = process.env.INTERNAL_APP_SECRET;
  if (!secret) {
    logger.warn('Skipping community broadcast for Recipe of the Day: INTERNAL_APP_SECRET is not set');
    return false;
  }

  const enDto = toDto(record, 'en');
  const heDto = record.titleHe ? toDto(record, 'he') : null;

  try {
    await axios.post(
      `${CHAT_SERVICE_BASE_URL}/internal/recipe-of-the-day`,
      {
        date: enDto.date,
        pierreMessage: enDto.pierreMessage,
        ...(heDto ? { pierreMessageHe: heDto.pierreMessage } : {}),
        recipe: {
          title: enDto.title,
          instructions: enDto.instructions,
          healthScore: enDto.healthScore,
          imageUrl: enDto.imageUrl,
          ingredients: enDto.ingredients,
          recipeBy: 'Chef Pierre',
        },
        ...(heDto
          ? {
              recipeHe: {
                title: heDto.title,
                instructions: heDto.instructions,
                healthScore: heDto.healthScore,
                imageUrl: heDto.imageUrl,
                ingredients: heDto.ingredients,
                recipeBy: 'Chef Pierre',
              },
            }
          : {}),
      },
      {
        headers: {
          'Content-Type': 'application/json',
          'X-App-Secret': secret,
        },
        timeout: 10000,
      },
    );
    return true;
  } catch (error) {
    logger.warn(`Failed to broadcast Recipe of the Day (${enDto.date}) to chat-service`, error);
    return false;
  }
};

const generateAndPersistForDate = async (date: string): Promise<StoredRecipeOfTheDayRecord> => {
  const existing = await prisma.recipeOfTheDay.findUnique({ where: { date } });
  if (existing) {
    if (!existing.communityBroadcasted) {
      const broadcasted = await broadcastToCommunityChat(existing);
      if (broadcasted) {
        return prisma.recipeOfTheDay.update({
          where: { id: existing.id },
          data: { communityBroadcasted: true },
        });
      }
    }
    return existing;
  }

  const recentRows = await prisma.recipeOfTheDay.findMany({
    orderBy: { date: 'desc' },
    take: 14,
    select: { title: true },
  });
  const recentTitles = recentRows.map((row) => row.title);

  logger.info(`Generating Recipe of the Day for ${date} (excluding ${recentTitles.length} recent titles)`);

  const aiResponse = await axios.post<AiRecipeOfTheDayResponse>(
    `${AI_SERVICE_BASE_URL}/recipe-of-the-day`,
    {
      date,
      recent_titles: recentTitles,
    },
    { timeout: 60000 },
  );

  const generatedEn = aiResponse.data?.recipe;
  const generatedHe = aiResponse.data?.recipe_he;
  const pierreMessage = aiResponse.data?.pierre_message?.trim()
    || `Bonjour bakers! Today's Recipe of the Day is ${generatedEn?.title ?? 'a special surprise'}.`;
  const pierreMessageHe = aiResponse.data?.pierre_message_he?.trim() || null;

  if (!generatedEn || !generatedEn.title) {
    throw new Error('AI service returned an invalid Recipe of the Day payload');
  }

  const ingredients = await enrichIngredientsWithIcons(generatedEn.ingredients ?? []);
  const ingredientsHe = generatedHe
    ? mapSimpleIngredients(generatedHe.ingredients ?? [])
    : null;
  const healthScore = Math.max(
    0,
    Math.min(100, Math.round(Number(generatedEn.health_score ?? generatedEn.healthScore ?? 75))),
  );

  let createdRecord: StoredRecipeOfTheDayRecord;
  try {
    createdRecord = await prisma.recipeOfTheDay.create({
      data: {
        date,
        title: generatedEn.title,
        titleHe: generatedHe?.title ?? null,
        instructions: generatedEn.instructions ?? [],
        instructionsHe: generatedHe?.instructions ?? [],
        healthScore,
        imageUrl: DEFAULT_RECIPE_IMAGE_URL,
        ingredients: ingredients as unknown as object,
        ingredientsHe: (ingredientsHe ?? undefined) as unknown as object | undefined,
        pierreMessage,
        pierreMessageHe,
        communityBroadcasted: false,
      },
    });
  } catch (error) {
    const racedRecord = await prisma.recipeOfTheDay.findUnique({ where: { date } });
    if (racedRecord) {
      return racedRecord;
    }
    throw error;
  }

  const broadcasted = await broadcastToCommunityChat(createdRecord);
  if (broadcasted) {
    return prisma.recipeOfTheDay.update({
      where: { id: createdRecord.id },
      data: { communityBroadcasted: true },
    });
  }

  return createdRecord;
};

export const getOrGenerateRecipeOfTheDay = async (
  lang: SupportedLanguage = 'en',
): Promise<RecipeOfTheDayDTO> => {
  const date = getTodayDateString();
  const existing = await prisma.recipeOfTheDay.findUnique({ where: { date } });

  if (existing && existing.communityBroadcasted) {
    return toDto(existing, lang);
  }

  let promise = inFlightByDate.get(date);
  if (!promise) {
    promise = generateAndPersistForDate(date).finally(() => {
      inFlightByDate.delete(date);
    });
    inFlightByDate.set(date, promise);
  }

  const record = await promise;
  return toDto(record, lang);
};

export const startRecipeOfTheDayScheduler = (): void => {
  const startupTimer = setTimeout(() => {
    void getOrGenerateRecipeOfTheDay().catch((error) => {
      logger.warn('Startup Recipe of the Day check failed (will retry on schedule or request)', error);
    });
  }, 3000);
  startupTimer.unref();

  const interval = setInterval(() => {
    void getOrGenerateRecipeOfTheDay().catch((error) => {
      logger.warn('Scheduled Recipe of the Day check failed', error);
    });
  }, SCHEDULER_CHECK_INTERVAL_MS);
  interval.unref();
};
