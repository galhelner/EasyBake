import axios from 'axios';
import { z } from 'zod';
import prisma from '../lib/prismaClient';
import logger from '../lib/logger';

const ingredientSchema = z.object({
  name: z.string().min(1),
  nameHe: z.string().min(1),
});

const ingredientArchiveSchema = z.array(ingredientSchema).min(1);

const AI_SERVICE_API_BASE_URL = (process.env.AI_SERVICE_URL ?? 'http://127.0.0.1:8000/api').replace(/\/$/, '');

const normalizeIngredientName = (name: string): string => name.trim().toLowerCase();

export const loadIngredientsArchive = async (): Promise<number> => {
  logger.info('Requesting ingredient archive from ai-service');

  const response = await axios.post(`${AI_SERVICE_API_BASE_URL}/generate-ingredients`, {});

  const archive = ingredientArchiveSchema.parse(response.data);

  const ingredientsByName = new Map<string, string>();
  for (const ingredient of archive) {
    const normalizedName = normalizeIngredientName(ingredient.name);
    const normalizedNameHe = ingredient.nameHe.trim();
    if (!normalizedName || !normalizedNameHe) {
      continue;
    }

    if (!ingredientsByName.has(normalizedName)) {
      ingredientsByName.set(normalizedName, normalizedNameHe);
    }
  }

  const ingredients = Array.from(ingredientsByName.entries());

  await Promise.all(
    ingredients.map(async ([name, nameHe]) => {
      try {
        await prisma.ingredient.upsert({
          where: { name },
          create: { name, nameHe },
          update: { nameHe },
        });
      } catch (error) {
        const message = error instanceof Error ? error.message : 'Unknown error';
        logger.warn(`Skipping archive upsert conflict for "${name}" / "${nameHe}": ${message}`);
      }
    }),
  );

  logger.info(
    `Ingredient archive loaded. Saved or refreshed ${ingredients.length} ingredients from ${archive.length} generated records.`,
  );

  return ingredients.length;
};
