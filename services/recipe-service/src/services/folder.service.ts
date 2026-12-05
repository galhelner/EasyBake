import prisma from '../lib/prismaClient';
import { ensureUser } from '../lib/dbHelpers';
import { AppError } from '../utils/errors';

export interface CreateFolderInput {
  authId: string;
  name: string;
  parentId?: string | null;
}

export interface UpdateFolderInput {
  authId: string;
  id: string;
  name?: string;
  parentId?: string | null;
}

const getDescendantFolderIds = async (folderId: string): Promise<string[]> => {
  const children = await prisma.folder.findMany({
    where: { parentId: folderId },
    select: { id: true },
  });
  let ids = children.map((c) => c.id);
  for (const child of children) {
    const childIds = await getDescendantFolderIds(child.id);
    ids = ids.concat(childIds);
  }
  return ids;
};

export const createFolder = async ({ authId, name, parentId }: CreateFolderInput) => {
  const user = await ensureUser(authId);

  if (parentId) {
    const parentFolder = await prisma.folder.findFirst({
      where: { id: parentId, userId: user.id },
    });
    if (!parentFolder) {
      throw new AppError(404, 'Parent folder not found');
    }
  }

  return prisma.folder.create({
    data: {
      name,
      userId: user.id,
      parentId: parentId || null,
    },
  });
};

export const getFolders = async (authId: string) => {
  const user = await ensureUser(authId);

  return prisma.folder.findMany({
    where: { userId: user.id },
    orderBy: { name: 'asc' },
  });
};

export const updateFolder = async ({ authId, id, name, parentId }: UpdateFolderInput) => {
  const user = await ensureUser(authId);

  const folder = await prisma.folder.findFirst({
    where: { id, userId: user.id },
  });

  if (!folder) {
    throw new AppError(404, 'Folder not found');
  }

  if (parentId !== undefined) {
    if (parentId === folder.id) {
      throw new AppError(400, 'Cannot set parent to itself');
    }

    if (parentId) {
      const parentFolder = await prisma.folder.findFirst({
        where: { id: parentId, userId: user.id },
      });
      if (!parentFolder) {
        throw new AppError(404, 'Parent folder not found');
      }

      let currentParentId: string | null = parentId;
      while (currentParentId) {
        const parentObj: { parentId: string | null } | null = await prisma.folder.findUnique({
          where: { id: currentParentId },
          select: { parentId: true },
        });
        if (!parentObj) break;
        if (parentObj.parentId === folder.id) {
          throw new AppError(400, 'Cannot move folder to its own descendant');
        }
        currentParentId = parentObj.parentId;
      }
    }
  }

  return prisma.folder.update({
    where: { id: folder.id },
    data: {
      ...(name !== undefined ? { name } : {}),
      ...(parentId !== undefined ? { parentId: parentId || null } : {}),
    },
  });
};

export const deleteFolder = async (authId: string, id: string, purge: boolean): Promise<void> => {
  const user = await ensureUser(authId);

  const folder = await prisma.folder.findFirst({
    where: { id, userId: user.id },
  });

  if (!folder) {
    throw new AppError(404, 'Folder not found');
  }

  if (purge) {
    const allFolderIds = [folder.id, ...(await getDescendantFolderIds(folder.id))];

    await prisma.recipe.deleteMany({
      where: { folderId: { in: allFolderIds } },
    });

    await prisma.folder.delete({
      where: { id: folder.id },
    });
  } else {
    await prisma.recipe.updateMany({
      where: { folderId: folder.id },
      data: { folderId: folder.parentId },
    });

    await prisma.folder.updateMany({
      where: { parentId: folder.id },
      data: { parentId: folder.parentId },
    });

    await prisma.folder.delete({
      where: { id: folder.id },
    });
  }
};
