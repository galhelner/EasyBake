import { NextFunction, Request, Response } from 'express';
import { z } from 'zod';
import { AuthenticatedRequest } from '../middlewares/auth.middleware';
import { forwardError } from '../middlewares/errorHandler.middleware';
import * as authService from '../services/auth.service';

const registerSchema = z.object({
  email: z.string().email(),
  password: z.string().min(8),
  fullName: z.string().min(2).max(50),
});

const loginSchema = z.object({
  email: z.string().email(),
  password: z.string().min(1),
});

const refreshSchema = z.object({
  refresh_token: z.string().min(1),
});

const emailExistsBodySchema = z.object({
  email: z.string().email(),
});

export const emailExists = async (req: Request, res: Response, next?: NextFunction): Promise<void> => {
  const parsed = emailExistsBodySchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
    return;
  }

  try {
    const result = await authService.checkEmailExists(parsed.data.email);
    res.status(200).json(result);
  } catch (err) {
    forwardError(err, req, res, next, 'Failed to check email');
  }
};

export const register = async (req: AuthenticatedRequest, res: Response, next?: NextFunction): Promise<void> => {
  const parsed = registerSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
    return;
  }

  try {
    const result = await authService.registerUser(parsed.data);
    res.status(201).json(result);
  } catch (err) {
    forwardError(err, req, res, next, 'Failed to register');
  }
};

export const login = async (req: AuthenticatedRequest, res: Response, next?: NextFunction): Promise<void> => {
  const parsed = loginSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
    return;
  }

  try {
    const result = await authService.loginUser(parsed.data);
    res.status(200).json(result);
  } catch (err) {
    forwardError(err, req, res, next, 'Failed to login');
  }
};

export const refresh = async (req: Request, res: Response, next?: NextFunction): Promise<void> => {
  const parsed = refreshSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Validation error', details: parsed.error.flatten() });
    return;
  }

  try {
    const result = await authService.refreshUserSession(parsed.data.refresh_token);
    res.status(200).json(result);
  } catch (err) {
    forwardError(err, req, res, next, 'Failed to refresh session');
  }
};
