import prisma from '../lib/prismaClient';
import { ensureIngredient, ensureUser } from '../lib/dbHelpers';
import { AppError } from '../utils/errors';

const prismaAny = prisma as any;

export interface CreateShoppingListItemInput {
  authId: string;
  ingredientName: string;
  checked?: boolean;
  amount?: string | null;
}

export interface UpdateShoppingListItemInput {
  authId: string;
  id: string;
  ingredientName?: string;
  checked?: boolean;
  amount?: string | null;
}

const mapShoppingListItem = (item: {
  id: string;
  checked: boolean;
  amount?: string | null;
  createdAt: Date;
  updatedAt: Date;
  ingredient: { id: string; name: string | null; nameHe?: string | null };
}) => ({
  id: item.id,
  checked: item.checked,
  amount: item.amount || null,
  createdAt: item.createdAt,
  updatedAt: item.updatedAt,
  ingredient: {
    id: item.ingredient.id,
    name: item.ingredient.name ?? item.ingredient.nameHe ?? '',
    nameHe: item.ingredient.nameHe ?? null,
  },
});

export const getShoppingList = async (authId: string) => {
  const user = await ensureUser(authId);

  const shoppingListItems = await prismaAny.shoppingListItem.findMany({
    where: { userId: user.id },
    include: {
      ingredient: true,
    },
    orderBy: {
      updatedAt: 'desc',
    },
  });

  return shoppingListItems.map(mapShoppingListItem);
};

export const createShoppingListItem = async ({
  authId,
  ingredientName,
  checked = false,
  amount = null,
}: CreateShoppingListItemInput) => {
  const user = await ensureUser(authId);
  const ingredient = await ensureIngredient(ingredientName);

  const shoppingListItem = await prismaAny.shoppingListItem.upsert({
    where: {
      userId_ingredientId: {
        userId: user.id,
        ingredientId: ingredient.id,
      },
    },
    update: {
      checked,
      amount,
    },
    create: {
      userId: user.id,
      ingredientId: ingredient.id,
      checked,
      amount,
    },
    include: {
      ingredient: true,
    },
  });

  return mapShoppingListItem(shoppingListItem);
};

export const updateShoppingListItem = async ({
  authId,
  id,
  ingredientName,
  checked,
  amount,
}: UpdateShoppingListItemInput) => {
  const user = await ensureUser(authId);

  const existingItem = await prismaAny.shoppingListItem.findFirst({
    where: {
      id,
      userId: user.id,
    },
    include: {
      ingredient: true,
    },
  });

  if (!existingItem) {
    throw new AppError(404, 'Shopping list item not found');
  }

  const nextIngredientName = ingredientName?.trim();
  if (!nextIngredientName && typeof checked !== 'boolean' && amount === undefined) {
    throw new AppError(400, 'Validation error');
  }

  if (nextIngredientName) {
    const ingredient = await ensureIngredient(nextIngredientName);

    if (ingredient.id !== existingItem.ingredientId) {
      const conflictingItem = await prismaAny.shoppingListItem.findUnique({
        where: {
          userId_ingredientId: {
            userId: user.id,
            ingredientId: ingredient.id,
          },
        },
      });

      if (conflictingItem && conflictingItem.id !== existingItem.id) {
        const mergedChecked = Boolean(conflictingItem.checked || existingItem.checked || checked);
        const mergedAmount = amount !== undefined ? amount : conflictingItem.amount || existingItem.amount;

        const [updatedItem] = await prisma.$transaction([
          prismaAny.shoppingListItem.update({
            where: { id: conflictingItem.id },
            data: {
              checked: mergedChecked,
              amount: mergedAmount,
            },
            include: {
              ingredient: true,
            },
          }),
          prismaAny.shoppingListItem.delete({
            where: { id: existingItem.id },
          }),
        ]);

        return mapShoppingListItem(updatedItem);
      }
    }

    const updatedItem = await prismaAny.shoppingListItem.update({
      where: { id: existingItem.id },
      data: {
        ingredientId: ingredient.id,
        ...(typeof checked === 'boolean' ? { checked } : {}),
        ...(amount !== undefined ? { amount } : {}),
      },
      include: {
        ingredient: true,
      },
    });

    return mapShoppingListItem(updatedItem);
  }

  const updatedItem = await prismaAny.shoppingListItem.update({
    where: { id: existingItem.id },
    data: {
      ...(typeof checked === 'boolean' ? { checked } : {}),
      ...(amount !== undefined ? { amount } : {}),
    },
    include: {
      ingredient: true,
    },
  });

  return mapShoppingListItem(updatedItem);
};

export const deleteShoppingListItem = async (authId: string, id: string): Promise<void> => {
  const user = await ensureUser(authId);

  const existingItem = await prismaAny.shoppingListItem.findFirst({
    where: {
      id,
      userId: user.id,
    },
    select: { id: true },
  });

  if (!existingItem) {
    throw new AppError(404, 'Shopping list item not found');
  }

  await prismaAny.shoppingListItem.delete({
    where: { id: existingItem.id },
  });
};
