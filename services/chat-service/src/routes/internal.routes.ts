import { Router } from 'express';
import { Server } from 'socket.io';
import { createInternalController } from '../controllers/internal.controller';
import { enforceInternalAppSecret } from '../middlewares/internalSecret.middleware';

export const createInternalRouter = (io: Server): Router => {
  const router = Router();
  const internalController = createInternalController(io);

  router.use(enforceInternalAppSecret);
  router.post('/recipe-of-the-day', internalController.broadcastRecipeOfTheDay);

  return router;
};
