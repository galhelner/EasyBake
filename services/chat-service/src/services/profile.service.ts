import getPrismaClient from '../lib/prismaClient';
import { AppError } from '../utils/errors';

export const getProfile = async (userId: string) => {
  const prisma = getPrismaClient();

  const user = await prisma.user.findUnique({
    where: { id: userId },
    select: { id: true, email: true, displayName: true, fullName: true },
  });

  if (!user) {
    throw new AppError(404, 'User not found');
  }

  return user;
};

export const updateDisplayName = async (userId: string, displayName?: string) => {
  const prisma = getPrismaClient();

  return prisma.user.update({
    where: { id: userId },
    data: { displayName },
    select: { id: true, displayName: true, email: true },
  });
};
