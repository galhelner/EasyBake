import { Router } from 'express';
import { emailExists, login, refresh, register } from '../controllers/auth.controller';

const router = Router();

router.post('/register', register);
router.post('/login', login);
router.post('/refresh', refresh);
router.post('/email-exists', emailExists);

export default router;

