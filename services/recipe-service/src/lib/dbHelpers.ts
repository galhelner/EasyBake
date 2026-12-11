import axios from 'axios';
import prisma from './prismaClient';
import logger from './logger';

const AI_SERVICE_BASE_URL = (process.env.AI_SERVICE_URL ?? 'http://127.0.0.1:8000/api').replace(/\/$/, '');
const HEBREW_CHAR_REGEX = /[\u0590-\u05FF]/;

export interface ResolvedIngredient {
  id: string;
  name: string | null;
  nameHe: string | null;
}

export interface TranslatedIngredientPair {
  name: string;
  nameHe: string;
}

export const normalizeIngredientName = (value: string): string => value.trim().toLowerCase();

export const containsHebrew = (value: string): boolean => HEBREW_CHAR_REGEX.test(value);

export const getIngredientDisplayName = (ingredient: {
  name?: string | null;
  nameHe?: string | null;
}): string => ingredient.name ?? ingredient.nameHe ?? '';

export const ensureUser = async (authId: string): Promise<{ id: string }> => {
  const existingUser = await prisma.user.findUnique({
    where: { authId },
    select: { id: true },
  });

  if (existingUser) {
    return existingUser;
  }

  return prisma.user.create({
    data: { authId },
    select: { id: true },
  });
};

const translateIngredientsViaAi = async (
  names: string[],
): Promise<TranslatedIngredientPair[] | null> => {
  if (names.length === 0) {
    return [];
  }

  try {
    const response = await axios.post<{ ingredients?: TranslatedIngredientPair[] }>(
      `${AI_SERVICE_BASE_URL}/translate-ingredients`,
      { ingredients: names },
      { timeout: 8000 },
    );

    const pairs = response.data?.ingredients;
    if (!Array.isArray(pairs) || pairs.length !== names.length) {
      return null;
    }

    return pairs.map((pair) => ({
      name: normalizeIngredientName(pair.name),
      nameHe: pair.nameHe.trim(),
    }));
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Unknown error';
    logger.warn(`Failed to translate ingredients via ai-service: ${message}`);
    return null;
  }
};

const findExistingByNames = async (names: string[]): Promise<ResolvedIngredient[]> => {
  if (names.length === 0) {
    return [];
  }

  return prisma.ingredient.findMany({
    where: {
      OR: [{ name: { in: names } }, { nameHe: { in: names } }],
    },
    select: {
      id: true,
      name: true,
      nameHe: true,
    },
  });
};

const indexIngredientsByName = (
  ingredients: ResolvedIngredient[],
): Map<string, ResolvedIngredient> => {
  const byName = new Map<string, ResolvedIngredient>();
  for (const ingredient of ingredients) {
    if (ingredient.name) {
      byName.set(normalizeIngredientName(ingredient.name), ingredient);
    }
    if (ingredient.nameHe) {
      byName.set(normalizeIngredientName(ingredient.nameHe), ingredient);
    }
  }
  return byName;
};

const upsertTranslatedIngredient = async (
  name: string | null,
  nameHe: string | null,
): Promise<ResolvedIngredient> => {
  const conditions = [];
  if (name) {
    conditions.push({ name });
  }
  if (nameHe) {
    conditions.push({ nameHe });
  }

  const existing = await prisma.ingredient.findFirst({
    where: { OR: conditions },
    select: { id: true, name: true, nameHe: true },
  });

  if (existing) {
    const needsNameUpdate = !existing.name && Boolean(name);
    const needsNameHeUpdate = !existing.nameHe && Boolean(nameHe);
    if (needsNameUpdate || needsNameHeUpdate) {
      try {
        return await prisma.ingredient.update({
          where: { id: existing.id },
          data: {
            ...(needsNameUpdate ? { name } : {}),
            ...(needsNameHeUpdate ? { nameHe } : {}),
          },
          select: { id: true, name: true, nameHe: true },
        });
      } catch {
        return existing;
      }
    }
    return existing;
  }

  try {
    return await prisma.ingredient.create({
      data: { name, nameHe },
      select: { id: true, name: true, nameHe: true },
    });
  } catch {
    const raced = await prisma.ingredient.findFirst({
      where: { OR: conditions },
      select: { id: true, name: true, nameHe: true },
    });
    if (raced) {
      return raced;
    }
    throw new Error(`Failed to resolve ingredient (${name ?? nameHe})`);
  }
};

export const ensureIngredients = async (
  ingredientNames: string[],
  preTranslatedByInputName?: Map<string, TranslatedIngredientPair>,
): Promise<Map<string, ResolvedIngredient>> => {
  const uniqueNormalized = Array.from(
    new Set(ingredientNames.map(normalizeIngredientName).filter(Boolean)),
  );

  const resolvedMap = new Map<string, ResolvedIngredient>();
  if (uniqueNormalized.length === 0) {
    return resolvedMap;
  }

  const existing = await findExistingByNames(uniqueNormalized);
  const existingByName = indexIngredientsByName(existing);

  const unmatched: string[] = [];
  for (const name of uniqueNormalized) {
    const found = existingByName.get(name);
    if (found) {
      resolvedMap.set(name, found);
    } else {
      unmatched.push(name);
    }
  }

  if (unmatched.length === 0) {
    return resolvedMap;
  }

  const needsAiTranslation: string[] = [];
  for (const name of unmatched) {
    if (!preTranslatedByInputName?.has(name)) {
      needsAiTranslation.push(name);
    }
  }

  const aiTranslatedPairs =
    needsAiTranslation.length > 0 ? await translateIngredientsViaAi(needsAiTranslation) : [];
  const aiByInputName = new Map<string, TranslatedIngredientPair>();
  for (let i = 0; i < needsAiTranslation.length; i += 1) {
    const pair = aiTranslatedPairs?.[i];
    if (pair) {
      aiByInputName.set(needsAiTranslation[i], pair);
    }
  }

  for (const inputName of unmatched) {
    const translated = preTranslatedByInputName?.get(inputName) ?? aiByInputName.get(inputName);

    const candidateName =
      translated?.name || (containsHebrew(inputName) ? null : inputName);
    const candidateNameHe =
      translated?.nameHe || (containsHebrew(inputName) ? inputName : null);

    const resolved = await upsertTranslatedIngredient(candidateName, candidateNameHe);
    resolvedMap.set(inputName, resolved);
  }

  return resolvedMap;
};

export const ensureIngredient = async (
  ingredientName: string,
): Promise<ResolvedIngredient> => {
  const normalizedName = normalizeIngredientName(ingredientName);
  const resolved = await ensureIngredients([normalizedName]);
  const ingredient = resolved.get(normalizedName);
  if (!ingredient) {
    throw new Error('Ingredient name cannot be empty');
  }
  return ingredient;
};
