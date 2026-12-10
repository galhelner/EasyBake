import { beforeEach, describe, expect, it, jest } from '@jest/globals';
import axios from 'axios';
import prisma from '../../lib/prismaClient';
import { ensureIngredient, ensureIngredients, getIngredientDisplayName } from '../../lib/dbHelpers';

jest.mock('axios');
jest.mock('../../lib/prismaClient', () => ({
  __esModule: true,
  default: {
    ingredient: {
      findMany: jest.fn(),
      findFirst: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    user: {
      findUnique: jest.fn(),
      create: jest.fn(),
    },
  },
}));

const mockedAxios = axios as jest.Mocked<typeof axios>;
type AsyncMock = jest.Mock<(...args: unknown[]) => Promise<unknown>>;
const mockedPrisma = prisma as unknown as {
  ingredient: {
    findMany: AsyncMock;
    findFirst: AsyncMock;
    create: AsyncMock;
    update: AsyncMock;
  };
};

describe('dbHelpers ingredient resolution', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('returns display name preferring English with Hebrew fallback', () => {
    expect(getIngredientDisplayName({ name: 'apple', nameHe: 'תפוח' })).toBe('apple');
    expect(getIngredientDisplayName({ name: null, nameHe: 'תפוח' })).toBe('תפוח');
    expect(getIngredientDisplayName({ name: null, nameHe: null })).toBe('');
  });

  it('resolves existing English or Hebrew ingredients without calling ai-service', async () => {
    const existingApple = { id: 'ing-1', name: 'apple', nameHe: 'תפוח' };
    mockedPrisma.ingredient.findMany.mockResolvedValue([existingApple]);

    const resolved = await ensureIngredients(['Apple', 'תפוח']);

    expect(mockedAxios.post).not.toHaveBeenCalled();
    expect(resolved.get('apple')).toEqual(existingApple);
    expect(resolved.get('תפוח')).toEqual(existingApple);
  });

  it('translates unknown ingredients via ai-service and reuses existing canonical row', async () => {
    const existingApple = { id: 'ing-1', name: 'apple', nameHe: null };
    const updatedApple = { id: 'ing-1', name: 'apple', nameHe: 'תפוח' };

    mockedPrisma.ingredient.findMany.mockResolvedValue([]);
    mockedAxios.post.mockResolvedValue({
      data: {
        ingredients: [{ name: 'apple', nameHe: 'תפוח' }],
      },
    });
    mockedPrisma.ingredient.findFirst.mockResolvedValue(existingApple);
    mockedPrisma.ingredient.update.mockResolvedValue(updatedApple);

    const result = await ensureIngredient('תפוח');

    expect(mockedAxios.post).toHaveBeenCalledTimes(1);
    expect(mockedPrisma.ingredient.update).toHaveBeenCalledWith({
      where: { id: 'ing-1' },
      data: { nameHe: 'תפוח' },
      select: { id: true, name: true, nameHe: true },
    });
    expect(result).toEqual(updatedApple);
  });

  it('falls back to script detection when ai-service fails', async () => {
    const createdHebrew = { id: 'ing-2', name: null, nameHe: 'מנגו' };

    mockedPrisma.ingredient.findMany.mockResolvedValue([]);
    mockedAxios.post.mockRejectedValue(new Error('network error'));
    mockedPrisma.ingredient.findFirst.mockResolvedValue(null);
    mockedPrisma.ingredient.create.mockResolvedValue(createdHebrew);

    const result = await ensureIngredient('מנגו');

    expect(mockedPrisma.ingredient.create).toHaveBeenCalledWith({
      data: { name: null, nameHe: 'מנגו' },
      select: { id: true, name: true, nameHe: true },
    });
    expect(result).toEqual(createdHebrew);
  });
});
