import { NextFunction, Response } from 'express';
import { z } from 'zod';
import { AuthenticatedRequest } from '../middlewares/auth.middleware';
import { forwardError } from '../middlewares/errorHandler.middleware';
import * as shoppingListService from '../services/shoppingList.service';

const shoppingListItemSchema = z.object({
  ingredientName: z.string().trim().min(1),
  checked: z.boolean().optional(),
  amount: z.string().trim().optional().nullable(),
});

const updateShoppingListItemSchema = z
  .object({
    ingredientName: z.string().trim().min(1).optional(),
    checked: z.boolean().optional(),
    amount: z.string().trim().optional().nullable(),
  })
  .refine((value) => value.ingredientName !== undefined || value.checked !== undefined || value.amount !== undefined, {
    message: 'At least one field must be provided',
  });

export const getShoppingList = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const items = await shoppingListService.getShoppingList(req.user.id);
    res.json(items);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to fetch shopping list');
  }
};

export const createShoppingListItem = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const parsed = shoppingListItemSchema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
      return;
    }

    const item = await shoppingListService.createShoppingListItem({
      authId: req.user.id,
      ingredientName: parsed.data.ingredientName,
      checked: parsed.data.checked,
      amount: parsed.data.amount,
    });

    res.status(201).json(item);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to create shopping list item');
  }
};

export const updateShoppingListItem = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const parsed = updateShoppingListItemSchema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
      return;
    }

    const id = Array.isArray(req.params.id) ? req.params.id[0] : req.params.id;
    const updatedItem = await shoppingListService.updateShoppingListItem({
      authId: req.user.id,
      id,
      ingredientName: parsed.data.ingredientName,
      checked: parsed.data.checked,
      amount: parsed.data.amount,
    });

    res.json(updatedItem);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to update shopping list item');
  }
};

export const deleteShoppingListItem = async (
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
    await shoppingListService.deleteShoppingListItem(req.user.id, id);

    res.status(204).send();
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to delete shopping list item');
  }
};
