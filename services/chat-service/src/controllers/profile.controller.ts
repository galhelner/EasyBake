import { NextFunction, Response } from 'express';
import { Server } from 'socket.io';
import { z } from 'zod';
import logger from '../lib/logger';
import { AuthenticatedRequest } from '../middlewares/auth.middleware';
import { forwardError } from '../middlewares/errorHandler.middleware';
import * as profileService from '../services/profile.service';
import { COMMUNITY_ROOM } from '../sockets/chat.socket';

const updateProfileSchema = z.object({
  displayName: z.string().optional(),
});

export const createProfileController = (io: Server) => ({
  getProfile: async (
    req: AuthenticatedRequest,
    res: Response,
    next?: NextFunction,
  ): Promise<void> => {
    try {
      if (!req.user) {
        res.status(401).json({ message: 'Unauthorized' });
        return;
      }

      const user = await profileService.getProfile(req.user.userId);
      res.status(200).json(user);
    } catch (error) {
      logger.error('Failed to fetch profile', error);
      forwardError(error, req, res, next, 'Failed to fetch profile');
    }
  },

  updateProfile: async (
    req: AuthenticatedRequest,
    res: Response,
    next?: NextFunction,
  ): Promise<void> => {
    try {
      if (!req.user) {
        res.status(401).json({ message: 'Unauthorized' });
        return;
      }

      const parsed = updateProfileSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ message: 'Invalid displayName' });
        return;
      }

      const updated = await profileService.updateDisplayName(
        req.user.userId,
        parsed.data.displayName,
      );

      logger.info(`📝 ${updated.email} updated display name to: "${parsed.data.displayName}"`);

      io.to(COMMUNITY_ROOM).emit('user_updated', {
        userId: updated.id,
        displayName: updated.displayName,
      });

      res.status(200).json({ success: true, user: updated });
    } catch (error) {
      logger.error('Failed to update profile', error);
      forwardError(error, req, res, next, 'Failed to update profile');
    }
  },
});
