import dotenv from 'dotenv';
dotenv.config();
import express, { Application } from 'express';
import { createServer } from 'http';
import { Server } from 'socket.io';
import logger from './lib/logger';
import { errorHandler } from './middlewares/errorHandler.middleware';
import { requestLogger } from './middlewares/requestLogger.middleware';
import messagesRoutes from './routes/messages.routes';
import { createProfileRouter } from './routes/profile.routes';
import { createInternalRouter } from './routes/internal.routes';
import { registerChatSocketHandlers } from './sockets/chat.socket';

const app: Application = express();
app.use(express.json());
app.use(requestLogger);

const httpServer = createServer(app);
const io = new Server(httpServer, {
  cors: {
    origin: '*',
    methods: ['GET', 'POST']
  }
});

const port = process.env.PORT || 4001;

app.get('/health', (_req, res) => {
  res.status(200).json({ status: 'ok', service: 'chat-service' });
});

app.use('/messages', messagesRoutes);
app.use('/profile', createProfileRouter(io));
app.use('/internal', createInternalRouter(io));
app.use(errorHandler);

registerChatSocketHandlers(io);

const handleShutdown = (signal: string): void => {
  logger.info(`Received ${signal}, shutting down gracefully...`);
  io.close();
  httpServer.close(() => {
    logger.info('Server closed');
    process.exit(0);
  });
};

httpServer.listen(Number(port), '0.0.0.0', () => {
  logger.info(`Chat service listening on port ${port}`);
});

process.on('SIGTERM', () => handleShutdown('SIGTERM'));
process.on('SIGINT', () => handleShutdown('SIGINT'));

export { io, app };
