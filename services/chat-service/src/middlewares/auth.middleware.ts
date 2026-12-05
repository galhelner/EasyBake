import { NextFunction, Request, Response } from 'express';
import { Socket } from 'socket.io';
import logger from '../lib/logger';
import getPrismaClient from '../lib/prismaClient';
import { getSupabaseClient } from '../lib/supabaseClient';

export interface AuthenticatedSocket extends Socket {
  userId?: string;
  userEmail?: string;
}

export interface AuthenticatedUser {
  userId: string;
  userEmail: string;
}

export interface AuthenticatedRequest extends Request {
  user?: AuthenticatedUser;
}

export const authenticateToken = async (token: string): Promise<AuthenticatedUser | null> => {
  try {
    if (!token) {
      return null;
    }

    const client = getSupabaseClient();
    const { data, error } = await client.auth.getUser(token);

    if (error || !data.user) {
      logger.warn('Token authentication failed');
      return null;
    }

    const prisma = getPrismaClient();
    const user = await prisma.user.findUnique({
      where: { authId: data.user.id }
    });

    if (!user) {
      logger.warn(`User not found in database for auth email: ${data.user.email}`);
      return null;
    }

    return {
      userId: user.id,
      userEmail: data.user.email || ''
    };
  } catch (error) {
    logger.error('Token authentication error', error);
    return null;
  }
};

export const requireAuth = async (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction,
): Promise<void> => {
  const authHeader = req.header('authorization') || req.header('Authorization');
  const token = authHeader?.startsWith('Bearer ')
    ? authHeader.slice('Bearer '.length).trim()
    : '';

  const authenticatedUser = await authenticateToken(token);
  if (!authenticatedUser) {
    res.status(401).json({ message: 'Unauthorized' });
    return;
  }

  req.user = authenticatedUser;
  next();
};

export const verifySocketAuth = async (socket: AuthenticatedSocket): Promise<boolean> => {
  try {
    const token = socket.handshake.auth.token as string;

    if (!token) {
      logger.warn('Socket connection attempt without token');
      return false;
    }

    const authenticatedUser = await authenticateToken(token);

    if (!authenticatedUser) {
      return false;
    }

    socket.userId = authenticatedUser.userId;
    socket.userEmail = authenticatedUser.userEmail;

    return true;
  } catch (error) {
    logger.error('Socket auth verification error', error);
    return false;
  }
};
