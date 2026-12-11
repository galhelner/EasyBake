import { unlink } from 'fs/promises';
import { NextFunction, Response } from 'express';
import { resolve } from 'path';
import { z } from 'zod';
import { AuthenticatedRequest } from '../middlewares/auth.middleware';
import { forwardError } from '../middlewares/errorHandler.middleware';
import logger from '../lib/logger';
import * as recipeService from '../services/recipe.service';
import * as recipeOfTheDayService from '../services/recipeOfTheDay.service';

export type { IngredientDTO, IngredientSuggestionDTO, RecipeDTO } from '../services/recipe.service';

const ingredientSchema = z.object({
  name: z.string().min(1),
  amount: z.string().trim().min(1).optional(),
});

const parseIngredients = (value: unknown): unknown => {
  if (value === undefined || value === null || value === '') {
    return [];
  }

  if (Array.isArray(value)) {
    return value;
  }

  if (typeof value === 'string') {
    try {
      return JSON.parse(value);
    } catch {
      return value
        .split(',')
        .map((name) => name.trim())
        .filter(Boolean)
        .map((name) => ({ name }));
    }
  }

  return value;
};

const parseInstructionSteps = (value: unknown): unknown => {
  if (value === undefined || value === null || value === '') {
    return [];
  }

  if (Array.isArray(value)) {
    return value;
  }

  if (typeof value === 'string') {
    try {
      const parsed = JSON.parse(value);
      if (Array.isArray(parsed)) {
        return parsed;
      }
    } catch {
      // Fall through to newline splitting.
    }

    return value
      .split(/\r?\n/)
      .map((step) => step.trim())
      .filter(Boolean);
  }

  return value;
};

const parseBooleanish = (value: unknown): boolean | undefined => {
  if (value === undefined || value === null || value === '') {
    return undefined;
  }

  if (typeof value === 'boolean') {
    return value;
  }

  if (typeof value === 'number') {
    if (value === 1) {
      return true;
    }
    if (value === 0) {
      return false;
    }
    return undefined;
  }

  if (typeof value === 'string') {
    const normalized = value.trim().toLowerCase();
    if (['true', '1', 'yes', 'y'].includes(normalized)) {
      return true;
    }
    if (['false', '0', 'no', 'n'].includes(normalized)) {
      return false;
    }
  }

  return undefined;
};

const parseOptionalHealthScore = (value: unknown): number | undefined => {
  if (value === undefined || value === null || value === '') {
    return undefined;
  }
  if (typeof value === 'number' && Number.isFinite(value)) {
    return Math.round(value);
  }
  if (typeof value === 'string') {
    const n = Number.parseInt(value.trim(), 10);
    return Number.isNaN(n) ? undefined : n;
  }
  return undefined;
};

const createRecipeSchema = z.object({
  title: z.string().min(1),
  instructions: z.preprocess(
    parseInstructionSteps,
    z.array(z.string().min(1)).default([]),
  ),
  ingredients: z.preprocess(parseIngredients, z.array(ingredientSchema).default([])),
  remove_image: z.preprocess(parseBooleanish, z.boolean().optional()).optional(),
  healthScore: z.preprocess(
    parseOptionalHealthScore,
    z.number().int().min(0).max(100).optional(),
  ),
  folderId: z.string().uuid().optional().nullable(),
  recipeBy: z.string().trim().optional(),
  generateMissingInstructions: z.preprocess(parseBooleanish, z.boolean().optional()).optional(),
}).strict();

const semanticSearchSchema = z.object({
  query: z.string().min(1),
});

const ingredientLookupSchema = z.object({
  q: z.string().trim().min(1),
});

const moveRecipeSchema = z.object({
  folderId: z.string().uuid().optional().nullable(),
});

const cleanupTempUpload = async (file?: Express.Multer.File): Promise<void> => {
  if (!file?.path) {
    return;
  }

  const absolutePath = resolve(file.path);

  try {
    await unlink(absolutePath);
    logger.info(`Cleaned up temporary file: ${absolutePath}`);
  } catch (error: any) {
    if (error?.code !== 'ENOENT') {
      console.warn(`Failed to clean temporary file at ${absolutePath}:`, error.message);
    } else {
      console.warn(`Temporary file not found at ${absolutePath} (may have been deleted already)`);
    }
  }
};

export const createRecipeFromImage = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    if (!req.file?.path) {
      res.status(400).json({ error: 'Image file is required' });
      return;
    }

    if (!req.file.mimetype || !req.file.mimetype.toLowerCase().startsWith('image/')) {
      res.status(400).json({ error: 'Uploaded file must be an image' });
      return;
    }

    const data = await recipeService.generateRecipeFromImage(req.file.path, req.file.mimetype);
    res.status(200).json(data);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to create recipe from image');
  } finally {
    await cleanupTempUpload(req.file);
  }
};

export const createRecipe = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const parsed = createRecipeSchema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
      return;
    }

    const recipe = await recipeService.createRecipe({
      authId: req.user.id,
      title: parsed.data.title,
      instructions: parsed.data.instructions,
      ingredients: parsed.data.ingredients,
      healthScore: parsed.data.healthScore,
      folderId: parsed.data.folderId,
      recipeBy: parsed.data.recipeBy,
      generateMissingInstructions: parsed.data.generateMissingInstructions,
      file: req.file,
    });

    res.status(201).json(recipe);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to create recipe');
  } finally {
    await cleanupTempUpload(req.file);
  }
};

export const searchRecipes = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const parsed = semanticSearchSchema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
      return;
    }

    const recipes = await recipeService.searchRecipes(req.user.id, parsed.data.query);
    res.json(recipes);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to search recipes');
  }
};

export const searchIngredients = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const parsed = ingredientLookupSchema.safeParse(req.query);
    if (!parsed.success) {
      res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
      return;
    }

    const payload = await recipeService.searchIngredients(parsed.data.q);
    res.json(payload);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to search ingredients');
  }
};

export const getRecipes = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const recipes = await recipeService.getRecipes(req.user.id);
    res.json(recipes);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to fetch recipes');
  }
};

export const getRecipeById = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const id = Array.isArray(req.params.id) ? req.params.id[0] : req.params.id;
    const recipe = await recipeService.getRecipeById(id);
    res.json(recipe);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to fetch recipe');
  }
};

export const updateRecipe = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const id = Array.isArray(req.params.id) ? req.params.id[0] : req.params.id;
    const parsed = createRecipeSchema.safeParse(req.body);

    if (!parsed.success) {
      res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
      return;
    }

    const updated = await recipeService.updateRecipe(id, {
      authId: req.user.id,
      title: parsed.data.title,
      instructions: parsed.data.instructions,
      ingredients: parsed.data.ingredients,
      healthScore: parsed.data.healthScore,
      folderId: parsed.data.folderId,
      recipeBy: parsed.data.recipeBy,
      generateMissingInstructions: parsed.data.generateMissingInstructions,
      file: req.file,
      removeImage: parsed.data.remove_image,
    });

    res.json(updated);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to update recipe');
  } finally {
    await cleanupTempUpload(req.file);
  }
};

export const deleteRecipe = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const id = Array.isArray(req.params.id) ? req.params.id[0] : req.params.id;
    await recipeService.deleteRecipe(req.user.id, id);

    res.status(204).send();
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to delete recipe');
  }
};

export const moveRecipe = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const id = Array.isArray(req.params.id) ? req.params.id[0] : req.params.id;
    const parsed = moveRecipeSchema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
      return;
    }

    const updated = await recipeService.moveRecipe(req.user.id, id, parsed.data.folderId);
    res.json(updated);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to move recipe');
  }
};

export const getRecipeOfTheDay = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    const rawLang = typeof req.query.lang === 'string'
      ? req.query.lang.trim().toLowerCase()
      : (req.header('Accept-Language')?.trim().toLowerCase() ?? 'en');
    const lang = rawLang.startsWith('he') ? 'he' : 'en';

    const recipe = await recipeOfTheDayService.getOrGenerateRecipeOfTheDay(lang);
    res.json(recipe);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to fetch recipe of the day');
  }
};
