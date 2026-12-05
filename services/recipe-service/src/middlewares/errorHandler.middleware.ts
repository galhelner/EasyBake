import { NextFunction, Request, Response } from 'express';
import logger from '../lib/logger';
import { AppError } from '../utils/errors';

export class InternalServerError extends Error {
  public readonly statusCode = 500;
  public readonly causeError: unknown;

  constructor(message: string, causeError: unknown) {
    super(message);
    this.name = 'InternalServerError';
    this.causeError = causeError;
    Object.setPrototypeOf(this, InternalServerError.prototype);
  }
}

export const errorHandler = (
  err: unknown,
  req: Request,
  res: Response,
  _next: NextFunction,
): void => {
  void _next;

  if (err instanceof AppError) {
    res.status(err.statusCode).json({ error: err.message });
    return;
  }

  if (err instanceof InternalServerError) {
    const detail = err.causeError instanceof Error ? err.causeError.message : String(err.causeError);
    logger.error(`${err.message}: ${detail}`);
    res.status(500).json({ error: err.message });
    return;
  }

  const detail = err instanceof Error ? err.message : String(err);
  logger.error(`Unhandled error on ${req.method} ${req.originalUrl}: ${detail}`);
  res.status(500).json({ error: 'Internal server error' });
};

export const forwardError = (
  err: unknown,
  req: Request,
  res: Response,
  next: NextFunction | undefined,
  fallbackMessage: string,
): void => {
  const normalized = err instanceof AppError ? err : new InternalServerError(fallbackMessage, err);
  if (typeof next === 'function') {
    next(normalized);
    return;
  }
  errorHandler(normalized, req, res, (() => {}) as NextFunction);
};
