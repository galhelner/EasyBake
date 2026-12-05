import { NextFunction, Request, Response } from 'express';
import logger from '../lib/logger';
import { AppError } from '../utils/errors';

export const errorHandler = (
  err: unknown,
  _req: Request,
  res: Response,
  _next: NextFunction,
): void => {
  void _next;
  if (err instanceof AppError) {
    if (err.statusCode >= 500) {
      logger.error(err.message, err);
    } else {
      logger.warn(`${err.statusCode}: ${err.message}`);
    }
    res.status(err.statusCode).json({ message: err.message });
    return;
  }

  logger.error('Unhandled error', err);
  res.status(500).json({ message: 'Internal server error' });
};

export const forwardError = (
  err: unknown,
  req: Request,
  res: Response,
  next: NextFunction | undefined,
  fallbackMessage: string,
): void => {
  const normalized = err instanceof AppError
    ? err
    : new AppError(500, fallbackMessage, false);

  if (typeof next === 'function') {
    next(normalized);
    return;
  }

  errorHandler(normalized, req, res, (() => undefined) as NextFunction);
};
