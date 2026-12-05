import prisma from './prismaClient';

export const normalizeIngredientName = (value: string): string => value.trim().toLowerCase();

export const ensureUser = async (authId: string): Promise<{ id: string }> => {
  const existingUser = await prisma.user.findUnique({
    where: { authId },
    select: { id: true },
  });

  if (existingUser) {
    return existingUser;
  }

  return prisma.user.create({
    data: { authId },
    select: { id: true },
  });
};

export const ensureIngredient = async (
  ingredientName: string,
): Promise<{ id: string; name: string; icon: string }> => {
  const normalizedName = normalizeIngredientName(ingredientName);

  return prisma.ingredient.upsert({
    where: { name: normalizedName },
    update: {},
    create: { name: normalizedName },
    select: {
      id: true,
      name: true,
      icon: true,
    },
  });
};
