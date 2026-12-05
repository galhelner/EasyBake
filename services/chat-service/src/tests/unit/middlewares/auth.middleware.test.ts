import { beforeEach, describe, expect, it, jest } from '@jest/globals';
import { NextFunction, Response } from 'express';
import { AuthenticatedRequest, requireAuth } from '../../../middlewares/auth.middleware';
import getPrismaClient from '../../../lib/prismaClient';
import { getSupabaseClient } from '../../../lib/supabaseClient';

jest.mock('../../../lib/logger');
jest.mock('../../../lib/prismaClient');
jest.mock('../../../lib/supabaseClient');

describe('auth.middleware', () => {
  const mockGetUser = jest.fn<(token: string) => Promise<{ data: { user: unknown }; error: unknown }>>();
  const mockFindUnique = jest.fn<(...args: unknown[]) => Promise<unknown>>();

  beforeEach(() => {
    jest.clearAllMocks();
    (getSupabaseClient as ReturnType<typeof jest.fn>).mockReturnValue({
      auth: { getUser: mockGetUser },
    });
    (getPrismaClient as ReturnType<typeof jest.fn>).mockReturnValue({
      user: { findUnique: mockFindUnique },
    });
  });

  const makeRes = () => {
    const res = {
      status: jest.fn().mockReturnThis(),
      json: jest.fn().mockReturnThis(),
    } as unknown as Response;
    return res;
  };

  it('returns 401 when authorization header is missing', async () => {
    const req = {
      header: jest.fn().mockReturnValue(undefined),
    } as unknown as AuthenticatedRequest;
    const res = makeRes();
    const next = jest.fn() as unknown as NextFunction;

    await requireAuth(req, res, next);

    expect(res.status).toHaveBeenCalledWith(401);
    expect(res.json).toHaveBeenCalledWith({ message: 'Unauthorized' });
    expect(next).not.toHaveBeenCalled();
  });

  it('attaches user and calls next when token and prisma user are valid', async () => {
    mockGetUser.mockResolvedValue({
      data: { user: { id: 'auth-1', email: 'chef@example.com' } },
      error: null,
    });
    mockFindUnique.mockResolvedValue({ id: 'prisma-user-1' });

    const req = {
      header: jest.fn().mockReturnValue('Bearer valid-token'),
    } as unknown as AuthenticatedRequest;
    const res = makeRes();
    const next = jest.fn() as unknown as NextFunction;

    await requireAuth(req, res, next);

    expect(req.user).toEqual({
      userId: 'prisma-user-1',
      userEmail: 'chef@example.com',
    });
    expect(next).toHaveBeenCalled();
  });
});
