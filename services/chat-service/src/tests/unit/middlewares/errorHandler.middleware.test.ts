import { describe, expect, it, jest } from '@jest/globals';
import { NextFunction, Request, Response } from 'express';
import { errorHandler, forwardError } from '../../../middlewares/errorHandler.middleware';
import { AppError } from '../../../utils/errors';

jest.mock('../../../lib/logger');

describe('errorHandler.middleware', () => {
  const makeRes = () => {
    const res = {
      status: jest.fn().mockReturnThis(),
      json: jest.fn().mockReturnThis(),
    } as unknown as Response;
    return res;
  };

  it('serializes AppError statusCode and message', () => {
    const res = makeRes();
    errorHandler(new AppError(404, 'User not found'), {} as Request, res, jest.fn() as NextFunction);

    expect(res.status).toHaveBeenCalledWith(404);
    expect(res.json).toHaveBeenCalledWith({ message: 'User not found' });
  });

  it('returns 500 for unknown errors', () => {
    const res = makeRes();
    errorHandler(new Error('boom'), {} as Request, res, jest.fn() as NextFunction);

    expect(res.status).toHaveBeenCalledWith(500);
    expect(res.json).toHaveBeenCalledWith({ message: 'Internal server error' });
  });

  it('forwards normalized AppError to next when provided', () => {
    const res = makeRes();
    const next = jest.fn();

    forwardError(new Error('db fail'), {} as Request, res, next as unknown as NextFunction, 'Failed to fetch');

    expect(next).toHaveBeenCalledWith(expect.any(AppError));
    const passed = next.mock.calls[0][0] as AppError;
    expect(passed.statusCode).toBe(500);
    expect(passed.message).toBe('Failed to fetch');
  });
});
