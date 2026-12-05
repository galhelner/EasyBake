import { Router } from 'express';
import { getMessages } from '../controllers/messages.controller';
import { requireAuth } from '../middlewares/auth.middleware';

const router = Router();

router.get('/', requireAuth, getMessages);

export default router;
