import { NextFunction, Request, Response } from 'express';
import { Server } from 'socket.io';
import { z } from 'zod';
import logger from '../lib/logger';
import { forwardError } from '../middlewares/errorHandler.middleware';
import { saveRecipeOfTheDayMessages } from '../services/chat.service';
import { COMMUNITY_ROOM } from '../sockets/chat.socket';

const recipeOfTheDayPayloadSchema = z.object({
  date: z.string().min(1),
  pierreMessage: z.string().min(1),
  pierreMessageHe: z.string().min(1).optional(),
  recipe: z.object({
    title: z.string().min(1),
  }).passthrough(),
  recipeHe: z.object({
    title: z.string().min(1),
  }).passthrough().optional(),
});

export const createInternalController = (io: Server) => ({
  broadcastRecipeOfTheDay: async (
    req: Request,
    res: Response,
    next?: NextFunction,
  ): Promise<void> => {
    try {
      const parsed = recipeOfTheDayPayloadSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({
          error: 'Validation error',
          details: parsed.error.flatten(),
        });
        return;
      }

      const { textMessage, recipeMessage } = await saveRecipeOfTheDayMessages(parsed.data);

      io.to(COMMUNITY_ROOM).emit('new_message', textMessage);
      io.to(COMMUNITY_ROOM).emit('new_message', recipeMessage);

      logger.info(`📢 Broadcasted Recipe of the Day (${parsed.data.date}): "${parsed.data.recipe.title}"`);
      res.status(200).json({
        broadcasted: true,
        textMessageId: textMessage.id,
        recipeMessageId: recipeMessage.id,
      });
    } catch (error) {
      logger.error('Failed to broadcast Recipe of the Day', error);
      forwardError(error, req, res, next, 'Failed to broadcast Recipe of the Day');
    }
  },
});
