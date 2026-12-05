import { NextFunction, Response } from 'express';
import { z } from 'zod';
import { AuthenticatedRequest } from '../middlewares/auth.middleware';
import { forwardError } from '../middlewares/errorHandler.middleware';
import * as folderService from '../services/folder.service';

const createFolderSchema = z.object({
  name: z.string().trim().min(1),
  parentId: z.string().uuid().optional().nullable(),
});

const updateFolderSchema = z.object({
  name: z.string().trim().min(1).optional(),
  parentId: z.string().uuid().optional().nullable(),
});

export const createFolder = async (req: AuthenticatedRequest, res: Response, next?: NextFunction): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const parsed = createFolderSchema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
      return;
    }

    const folder = await folderService.createFolder({
      authId: req.user.id,
      name: parsed.data.name,
      parentId: parsed.data.parentId,
    });

    res.status(201).json(folder);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to create folder');
  }
};

export const getFolders = async (req: AuthenticatedRequest, res: Response, next?: NextFunction): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const folders = await folderService.getFolders(req.user.id);
    res.json(folders);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to fetch folders');
  }
};

export const updateFolder = async (req: AuthenticatedRequest, res: Response, next?: NextFunction): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const parsed = updateFolderSchema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
      return;
    }

    const id = Array.isArray(req.params.id) ? req.params.id[0] : req.params.id;
    const updated = await folderService.updateFolder({
      authId: req.user.id,
      id,
      name: parsed.data.name,
      parentId: parsed.data.parentId,
    });

    res.json(updated);
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to update folder');
  }
};

export const deleteFolder = async (req: AuthenticatedRequest, res: Response, next?: NextFunction): Promise<void> => {
  try {
    if (!req.user?.id) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const id = Array.isArray(req.params.id) ? req.params.id[0] : req.params.id;
    const purge = req.query.purge === 'true';

    await folderService.deleteFolder(req.user.id, id, purge);
    res.status(204).send();
  } catch (error) {
    forwardError(error, req, res, next, 'Failed to delete folder');
  }
};
