import 'dotenv/config';
import logger from '../lib/logger';
import prisma from '../lib/prismaClient';
import { loadIngredientsArchive } from '../services/ingredientArchive.service';

const run = async (): Promise<void> => {
  try {
    const savedCount = await loadIngredientsArchive();
    logger.info(`Ingredient archive import completed successfully. Saved count: ${savedCount}`);
  } catch (error: any) {
    logger.error(`Ingredient archive import failed: ${error?.message ?? 'Unknown error'}`);
    process.exitCode = 1;
  } finally {
    await prisma.$disconnect();
  }
};

void run();
