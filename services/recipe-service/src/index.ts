import dotenv from 'dotenv';
dotenv.config();
import express, { Application } from 'express';
import { json } from 'express';
import { rm } from 'fs/promises';
import { resolve } from 'path';
import cors from 'cors';
import authRouter from './routes/auth.routes';
import chatRouter from './routes/chat.routes';
import recipeRouter from './routes/recipe.routes';
import shoppingListRouter from './routes/shoppingList.routes';
import logger from './lib/logger';
import { requestLogger } from './middlewares/requestLogger.middleware';
import { enforceInternalAppSecret } from './middlewares/internalSecret.middleware';
import { errorHandler } from './middlewares/errorHandler.middleware';
import { startRecipeOfTheDayScheduler } from './services/recipeOfTheDay.service';

const app: Application = express();
const port = process.env.PORT || 4000;

app.use(cors({
  origin: '*', // Allows all origins (fine for development)
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'PATCH'],
  allowedHeaders: ['Content-Type', 'Authorization', 'X-App-Secret']
}));

app.use(json());
app.use(requestLogger);

app.get('/health', (_req, res) => {
  res.status(200).json({ status: 'ok', service: 'recipe-service' });
});

app.use(enforceInternalAppSecret);

app.use('/auth', authRouter);
app.use('/chat', chatRouter);
app.use('/recipes', recipeRouter);
app.use('/shopping-list', shoppingListRouter);

app.use(errorHandler);

const cleanupTmpFolder = async (): Promise<void> => {
  const tmpPath = resolve('tmp');
  try {
    await rm(tmpPath, { recursive: true, force: true });
    logger.info(`Cleaned up temporary folder: ${tmpPath}`);
  } catch (error) {
    console.warn(`Failed to clean up temporary folder: ${error}`);
  }
};

const handleShutdown = async (signal: string): Promise<void> => {
  logger.info(`Received ${signal}, shutting down gracefully...`);
  await cleanupTmpFolder();
  process.exit(0);
};

app.listen(Number(port), "0.0.0.0", () => {
  logger.info(`Recipe service listening on port ${port}`);
  startRecipeOfTheDayScheduler();
});

process.on('SIGTERM', () => handleShutdown('SIGTERM'));
process.on('SIGINT', () => handleShutdown('SIGINT'));
