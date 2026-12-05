import { NextFunction, Request, Response } from 'express';
import logger from '../lib/logger';

// Security layer: require an internal shared secret from the mobile app.
export const enforceInternalAppSecret = (
  req: Request,
  res: Response,
  next: NextFunction,
): void => {
  const expectedSecret = process.env.INTERNAL_APP_SECRET;
  const receivedSecret = req.header('X-App-Secret');

  if (!expectedSecret || receivedSecret !== expectedSecret) {
    logger.warn(`Unauthorized request rejected: ${req.method} ${req.originalUrl}`);
    res.status(401).json({ error: 'Unauthorized' });
    return;
  }

  next();
};
