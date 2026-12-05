import { Router } from 'express';
import { Server } from 'socket.io';
import { createProfileController } from '../controllers/profile.controller';
import { requireAuth } from '../middlewares/auth.middleware';

export const createProfileRouter = (io: Server): Router => {
  const router = Router();
  const profileController = createProfileController(io);

  router.get('/', requireAuth, profileController.getProfile);
  router.patch('/', requireAuth, profileController.updateProfile);

  return router;
};
