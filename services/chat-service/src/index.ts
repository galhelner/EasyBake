import dotenv from 'dotenv';
dotenv.config();
import express, { Application } from 'express';
import { createServer } from 'http';
import { Server, Socket } from 'socket.io';
import logger from './services/logger';
import { authenticateToken, verifySocketAuth, AuthenticatedSocket } from './middleware/socketAuth';
import { generateAssistantReply, saveMessage, getRecentMessages } from './services/chatService';

const app: Application = express();
app.use(express.json());

app.use((req, res, next) => {
  if (req.path === '/health') {
    next();
    return;
  }

  const startedAt = Date.now();

  res.on('finish', () => {
    const durationMs = Date.now() - startedAt;
    const message = `${req.method} ${req.originalUrl} ${res.statusCode} in ${durationMs}ms`;
    if (res.statusCode >= 500) {
      logger.error(message);
    } else if (res.statusCode >= 400) {
      logger.warn(message);
    } else {
      logger.info(message);
    }
  });

  next();
});

const httpServer = createServer(app);
const io = new Server(httpServer, {
  cors: {
    origin: '*',
    methods: ['GET', 'POST']
  }
});

const port = process.env.PORT || 4001;

// Health check endpoint
app.get('/health', (_req, res) => {
  res.status(200).json({ status: 'ok', service: 'chat-service' });
});

app.get('/messages', async (req, res) => {
  try {
    const authHeader = req.header('authorization') || req.header('Authorization');
    const token = authHeader?.startsWith('Bearer ')
      ? authHeader.slice('Bearer '.length).trim()
      : '';

    const authenticatedUser = await authenticateToken(token);

    if (!authenticatedUser) {
      res.status(401).json({ message: 'Unauthorized' });
      return;
    }

    const limitParam = Number(req.query.limit ?? 50);
    const limit = Number.isFinite(limitParam) && limitParam > 0
      ? Math.min(Math.floor(limitParam), 100)
      : 50;

    const messages = await getRecentMessages(limit);
    logger.info(`📨 ${authenticatedUser.userEmail} fetched ${messages.length} messages`);
    res.status(200).json(messages);
  } catch (error) {
    logger.error('Failed to fetch chat messages', error);
    res.status(500).json({ message: 'Failed to fetch messages' });
  }
});

// Get user profile (displayName, email)
app.get('/profile', async (req, res) => {
  try {
    const authHeader = req.header('authorization') || req.header('Authorization');
    const token = authHeader?.startsWith('Bearer ')
      ? authHeader.slice('Bearer '.length).trim()
      : '';

    const authenticatedUser = await authenticateToken(token);

    if (!authenticatedUser) {
      res.status(401).json({ message: 'Unauthorized' });
      return;
    }

    const prisma = (await import('./services/prismaClient')).default();

    const user = await prisma.user.findUnique({
      where: { id: authenticatedUser.userId },
      select: { id: true, email: true, displayName: true, fullName: true }
    });

    if (!user) {
      res.status(404).json({ message: 'User not found' });
      return;
    }

    res.status(200).json(user);
  } catch (error) {
    logger.error('Failed to fetch profile', error);
    res.status(500).json({ message: 'Failed to fetch profile' });
  }
});

// Update profile (displayName)
app.patch('/profile', async (req, res) => {
  try {
    const authHeader = req.header('authorization') || req.header('Authorization');
    const token = authHeader?.startsWith('Bearer ')
      ? authHeader.slice('Bearer '.length).trim()
      : '';

    const authenticatedUser = await authenticateToken(token);

    if (!authenticatedUser) {
      res.status(401).json({ message: 'Unauthorized' });
      return;
    }

    const { displayName } = req.body as { displayName?: string };

    if (displayName !== undefined && typeof displayName !== 'string') {
      res.status(400).json({ message: 'Invalid displayName' });
      return;
    }

    const prisma = (await import('./services/prismaClient')).default();

    const updated = await prisma.user.update({
      where: { id: authenticatedUser.userId },
      data: { displayName },
      select: { id: true, displayName: true, email: true }
    });

    logger.info(`📝 ${updated.email} updated display name to: "${displayName}"`);

    // Broadcast the name change to community
    io.to(COMMUNITY_ROOM).emit('user_updated', {
      userId: updated.id,
      displayName: updated.displayName
    });

    res.status(200).json({ success: true, user: updated });
  } catch (error) {
    logger.error('Failed to update profile', error);
    res.status(500).json({ message: 'Failed to update profile' });
  }
});

const COMMUNITY_ROOM = 'community-chat';
const AI_CHEF_TRIGGER = /@aichef\b/gi;

const stripAiChefMention = (content: string): string =>
  content.replace(AI_CHEF_TRIGGER, '').replace(/\s+/g, ' ').trim();

// Socket.IO connection handler
io.on('connection', async (socket: Socket) => {
  const authSocket = socket as AuthenticatedSocket;

  // Verify authentication
  const isAuthenticated = await verifySocketAuth(authSocket);

  if (!isAuthenticated) {
    logger.warn(`Unauthorized connection attempt: ${socket.id}`);
    socket.disconnect(true);
    return;
  }

  const userEmail = authSocket.userEmail || 'unknown';
  logger.info(`✓ User connected: ${userEmail}`);

  // Join the community chat room
  authSocket.join(COMMUNITY_ROOM);

  try {
    // Send recent messages to the newly connected user
    const recentMessages = await getRecentMessages(50);
    authSocket.emit('message_history', recentMessages);
  } catch (error) {
    logger.error(`Failed to send message history to ${userEmail}`, error);
    authSocket.emit('error', { message: 'Failed to load message history' });
  }

  // Notify others that a user joined
  io.to(COMMUNITY_ROOM).emit('user_joined', {
    userId: authSocket.userId,
    email: authSocket.userEmail,
    timestamp: new Date()
  });

  // Handle incoming messages
  authSocket.on('send_message', async (data: unknown) => {
    try {
      const messageData = data as Record<string, unknown>;
      const rawType = messageData.messageType;
      const normalizedType = typeof rawType === 'string' ? rawType.trim().toLowerCase() : 'text';
      const messageType =
        normalizedType === 'recipe'
          ? 'recipe'
          : normalizedType === 'ai-assistant'
            ? 'ai-assistant'
            : 'text';

      const rawContent = messageData.content;
      const trimmedContent =
        typeof rawContent === 'string' ? rawContent.trim() : '';

      if (trimmedContent.length > 500) {
        authSocket.emit('error', { message: 'Message is too long (max 500 characters)' });
        return;
      }

      const normalizedRecipeId =
        typeof messageData.recipeId === 'string'
          ? messageData.recipeId.trim()
          : '';

      if (messageType === 'recipe' && normalizedRecipeId.length === 0) {
        authSocket.emit('error', { message: 'Recipe id is required for recipe messages' });
        return;
      }

      if (messageType === 'recipe' && normalizedRecipeId.length > 128) {
        authSocket.emit('error', { message: 'Invalid recipe id' });
        return;
      }

      if (messageType === 'text' && trimmedContent.length === 0) {
        authSocket.emit('error', { message: 'Message cannot be empty' });
        return;
      }

      if (messageType === 'ai-assistant' && trimmedContent.length === 0) {
        authSocket.emit('error', { message: 'Message cannot be empty' });
        return;
      }

      const content = messageType === 'recipe'
        ? (trimmedContent || 'Shared a recipe')
        : trimmedContent;

      if (messageType === 'ai-assistant') {
        const question = stripAiChefMention(content);
        const assistantFallback = typeof messageData.assistantFallback === 'string'
          ? messageData.assistantFallback.trim()
          : '';
        if (question.length === 0) {
          authSocket.emit('error', { message: 'Message cannot be empty' });
          return;
        }

        let result;
        try {
          result = await generateAssistantReply(question, authSocket.userId as string);
        } catch (error) {
          logger.error(`AI assistant request failed for ${userEmail}`, error);
          if (assistantFallback.length > 0) {
            const savedAssistantMessage = await saveMessage('ai-chef', {
              content: assistantFallback,
              messageType: 'ai-assistant'
            });

            io.to(COMMUNITY_ROOM).emit('new_message', savedAssistantMessage);
            logger.info(`🤖 AI assistant fallback broadcasted for ${userEmail}`);
            return;
          }

          authSocket.emit('error', {
            message: 'AI assistant is temporarily unavailable. Please try again.'
          });
          return;
        }

        const { textReply, recipe } = result;

        if (!textReply && !recipe) {
          logger.warn(`AI assistant returned an empty reply for ${userEmail}`);
          if (assistantFallback.length > 0) {
            const savedAssistantMessage = await saveMessage('ai-chef', {
              content: assistantFallback,
              messageType: 'ai-assistant'
            });

            io.to(COMMUNITY_ROOM).emit('new_message', savedAssistantMessage);
            logger.info(`🤖 AI assistant fallback broadcasted for ${userEmail}`);
            return;
          }

          authSocket.emit('error', {
            message: 'AI assistant is temporarily unavailable. Please try again.'
          });
          return;
        }

        // 1. Send the friendly chat text message if present
        if (textReply) {
          const savedTextMessage = await saveMessage('ai-chef', {
            content: textReply,
            messageType: 'ai-assistant'
          });
          io.to(COMMUNITY_ROOM).emit('new_message', savedTextMessage);
          logger.info(`🤖 AI assistant text reply broadcasted for ${userEmail}`);
        }

        // 2. Send the recipe preview card if a recipe was generated
        if (recipe) {
          const savedRecipeMessage = await saveMessage('ai-chef', {
            content: recipe.title || 'Created Recipe',
            messageType: 'recipePreview',
            metadata: recipe
          });
          io.to(COMMUNITY_ROOM).emit('new_message', savedRecipeMessage);
          logger.info(`🤖 AI assistant recipe preview broadcasted for ${userEmail}`);
        }

        return;
      }

      // Save message to database
      const savedMessage = await saveMessage(authSocket.userId as string, {
        content,
        messageType,
        recipeId: messageType === 'recipe' ? normalizedRecipeId : null
      });

      // Emit message to all users in the community room
      io.to(COMMUNITY_ROOM).emit('new_message', savedMessage);

      const contentPreview = content.length > 50
        ? `${content.substring(0, 50)}...`
        : content;
      logger.info(`💬 ${messageType.toUpperCase()} message from ${userEmail}: "${contentPreview}"`);
    } catch (error) {
      logger.error(`Failed to process message from ${userEmail}`, error);
      authSocket.emit('error', { message: 'Failed to process message' });
    }
  });

  // Handle disconnection
  authSocket.on('disconnect', () => {
    logger.info(`✗ User disconnected: ${userEmail}`);

    // Notify others that a user left
    io.to(COMMUNITY_ROOM).emit('user_left', {
      userId: authSocket.userId,
      timestamp: new Date()
    });
  });

  // Handle socket errors
  authSocket.on('error', (error: unknown) => {
    logger.error(`Socket error for ${userEmail}`, error);
  });
});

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
