import { NextFunction, Response } from 'express';
import logger from '../lib/logger';
import { AuthenticatedRequest } from '../middlewares/auth.middleware';
import { forwardError } from '../middlewares/errorHandler.middleware';
import { getRecentMessages } from '../services/chat.service';

export const getMessages = async (
  req: AuthenticatedRequest,
  res: Response,
  next?: NextFunction,
): Promise<void> => {
  try {
    const limitParam = Number(req.query.limit ?? 50);
    const limit = Number.isFinite(limitParam) && limitParam > 0
      ? Math.min(Math.floor(limitParam), 100)
      : 50;

    const messages = await getRecentMessages(limit);
    logger.info(`📨 ${req.user?.userEmail ?? 'unknown'} fetched ${messages.length} messages`);
    res.status(200).json(messages);
  } catch (error) {
    logger.error('Failed to fetch chat messages', error);
    forwardError(error, req, res, next, 'Failed to fetch messages');
  }
};
