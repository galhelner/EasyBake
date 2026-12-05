import { beforeEach, describe, expect, it, jest } from '@jest/globals';
import { getProfile, updateDisplayName } from '../../../services/profile.service';
import getPrismaClient from '../../../lib/prismaClient';
import { AppError } from '../../../utils/errors';

jest.mock('../../../lib/prismaClient');

describe('profile.service', () => {
  const mockPrisma = {
    user: {
      findUnique: jest.fn<(...args: unknown[]) => Promise<unknown>>(),
      update: jest.fn<(...args: unknown[]) => Promise<unknown>>(),
    },
  };

  beforeEach(() => {
    jest.clearAllMocks();
    (getPrismaClient as ReturnType<typeof jest.fn>).mockReturnValue(mockPrisma);
  });

  describe('getProfile', () => {
    it('returns the user profile when found', async () => {
      const profile = {
        id: 'user-1',
        email: 'baker@example.com',
        displayName: 'Chef Baker',
        fullName: 'Baker Name',
      };
      mockPrisma.user.findUnique.mockResolvedValue(profile);

      const result = await getProfile('user-1');

      expect(result).toEqual(profile);
      expect(mockPrisma.user.findUnique).toHaveBeenCalledWith({
        where: { id: 'user-1' },
        select: { id: true, email: true, displayName: true, fullName: true },
      });
    });

    it('throws 404 AppError when user is not found', async () => {
      mockPrisma.user.findUnique.mockResolvedValue(null);

      await expect(getProfile('missing-id')).rejects.toThrow(AppError);
      await expect(getProfile('missing-id')).rejects.toMatchObject({
        statusCode: 404,
        message: 'User not found',
      });
    });
  });

  describe('updateDisplayName', () => {
    it('updates and returns the user display name', async () => {
      const updated = {
        id: 'user-1',
        displayName: 'New Name',
        email: 'baker@example.com',
      };
      mockPrisma.user.update.mockResolvedValue(updated);

      const result = await updateDisplayName('user-1', 'New Name');

      expect(result).toEqual(updated);
      expect(mockPrisma.user.update).toHaveBeenCalledWith({
        where: { id: 'user-1' },
        data: { displayName: 'New Name' },
        select: { id: true, displayName: true, email: true },
      });
    });
  });
});
