import { NextFunction, Response } from 'express';
import { z } from 'zod';
import { AuthenticatedRequest } from '../middlewares/auth.middleware';
import { forwardError } from '../middlewares/errorHandler.middleware';
import * as chatService from '../services/chat.service';
import { AppError } from '../utils/errors';

const chatRequestSchema = z
  .object({
    prompt: z.string().min(1),
    page_context: z.enum(['home', 'recipe_detail']),
    session_id: z.string().min(1),
    recipe_id: z.string().min(1).optional(),
  })
  .superRefine((value, ctx) => {
    if (value.page_context === 'recipe_detail' && !value.recipe_id) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['recipe_id'],
        message: 'recipe_id is required when page_context is recipe_detail',
      });
    }
  });

export const streamChat = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  const parsed = chatRequestSchema.safeParse(req.body);

  if (!parsed.success) {
    res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
    return;
  }

  if (!req.user?.id) {
    res.status(401).json({ error: 'Unauthorized' });
    return;
  }

  try {
    const { upstreamStream, handleChunk, saveAnswer } = await chatService.initiateChatStream({
      authId: req.user.id,
      authorizationHeader: req.headers.authorization || '',
      prompt: parsed.data.prompt,
      pageContext: parsed.data.page_context,
      sessionId: parsed.data.session_id,
      recipeId: parsed.data.recipe_id,
    });

    res.writeHead(200, {
      'Content-Type': 'text/event-stream',
      'Cache-Control': 'no-cache',
      Connection: 'keep-alive',
      'X-Accel-Buffering': 'no',
    });

    upstreamStream.pipe(res);
    upstreamStream.on('data', handleChunk);
    upstreamStream.on('end', saveAnswer);

    req.on('close', () => {
      saveAnswer();
      if (!upstreamStream.destroyed) {
        upstreamStream.destroy();
      }
    });
  } catch (error: any) {
    if (error instanceof AppError) {
      forwardError(error, req, res, next, error.message);
      return;
    }
    chatService.logAxiosFailure('AI Agent request failed', error);
    const statusCode = chatService.getAxiosStatusCode(error);
    forwardError(
      new AppError(statusCode, chatService.getUserFacingAxiosErrorMessage(error)),
      req,
      res,
      next,
      'AI Agent request failed',
    );
  }
};

export const getChatHistory = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const { pageContext, recipeId } = req.query;
    const history = await chatService.getChatHistory(req.user.id, pageContext, recipeId);

    res.json(history);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to fetch chef chat history');
  }
};

export const clearChatHistory = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const { pageContext, recipeId } = req.query;
    await chatService.clearChatHistory(req.user.id, pageContext, recipeId);

    res.json({ message: 'Chat history cleared successfully' });
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to clear chef chat history');
  }
};

export const internalSearchRecipes = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const { embedding } = req.body;
    if (!Array.isArray(embedding) || embedding.length === 0) {
      res.status(400).json({ error: 'Invalid or missing embedding array' });
      return;
    }

    const recipeDTOs = await chatService.internalSearchRecipes(req.user.id, embedding);
    res.json(recipeDTOs);
  } catch (error) {
    forwardError(error, req, res, next, 'Internal recipes search failed');
  }
};

export const internalAddToShoppingList = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const { items } = req.body;
    if (!Array.isArray(items)) {
      res.status(400).json({ error: 'Items array is required' });
      return;
    }

    const addedItems = await chatService.internalAddToShoppingList(req.user.id, items);
    res.json(addedItems);
  } catch (error) {
    forwardError(error, req, res, next, 'Internal add to shopping list failed');
  }
};

export const internalAddRecipeToShoppingList = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const { recipeName, recipeId } = req.body;
    const addedItems = await chatService.internalAddRecipeToShoppingList(req.user.id, recipeId, recipeName);
    res.json(addedItems);
  } catch (error) {
    forwardError(error, req, res, next, 'Internal add recipe to shopping list failed');
  }
};
