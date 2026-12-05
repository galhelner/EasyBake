import { Server, Socket } from 'socket.io';
import logger from '../lib/logger';
import { AuthenticatedSocket, verifySocketAuth } from '../middlewares/auth.middleware';
import {
  generateAssistantReply,
  getRecentMessages,
  saveMessage,
} from '../services/chat.service';

export const COMMUNITY_ROOM = 'community-chat';

const AI_CHEF_TRIGGER = /@aichef\b/gi;
const MAX_MESSAGE_LENGTH = 500;
const MAX_RECIPE_ID_LENGTH = 128;

const stripAiChefMention = (content: string): string =>
  content.replace(AI_CHEF_TRIGGER, '').replace(/\s+/g, ' ').trim();

interface ParsedMessagePayload {
  messageType: 'text' | 'recipe' | 'ai-assistant';
  content: string;
  recipeId: string;
  assistantFallback: string;
}

const parseSendMessagePayload = (
  data: unknown,
): { payload?: ParsedMessagePayload; error?: string } => {
  const messageData = (data ?? {}) as Record<string, unknown>;
  const rawType = messageData.messageType;
  const normalizedType = typeof rawType === 'string' ? rawType.trim().toLowerCase() : 'text';
  const messageType: ParsedMessagePayload['messageType'] =
    normalizedType === 'recipe'
      ? 'recipe'
      : normalizedType === 'ai-assistant'
        ? 'ai-assistant'
        : 'text';

  const rawContent = messageData.content;
  const trimmedContent = typeof rawContent === 'string' ? rawContent.trim() : '';

  if (trimmedContent.length > MAX_MESSAGE_LENGTH) {
    return { error: 'Message is too long (max 500 characters)' };
  }

  const recipeId = typeof messageData.recipeId === 'string'
    ? messageData.recipeId.trim()
    : '';

  if (messageType === 'recipe') {
    if (recipeId.length === 0) {
      return { error: 'Recipe id is required for recipe messages' };
    }
    if (recipeId.length > MAX_RECIPE_ID_LENGTH) {
      return { error: 'Invalid recipe id' };
    }
  } else if (trimmedContent.length === 0) {
    return { error: 'Message cannot be empty' };
  }

  const content = messageType === 'recipe'
    ? (trimmedContent || 'Shared a recipe')
    : trimmedContent;

  const assistantFallback = typeof messageData.assistantFallback === 'string'
    ? messageData.assistantFallback.trim()
    : '';

  return {
    payload: {
      messageType,
      content,
      recipeId,
      assistantFallback,
    },
  };
};

const emitAssistantFallbackOrError = async (
  io: Server,
  authSocket: AuthenticatedSocket,
  userEmail: string,
  assistantFallback: string,
): Promise<void> => {
  if (assistantFallback.length > 0) {
    const savedAssistantMessage = await saveMessage('ai-chef', {
      content: assistantFallback,
      messageType: 'ai-assistant',
    });
    io.to(COMMUNITY_ROOM).emit('new_message', savedAssistantMessage);
    logger.info(`🤖 AI assistant fallback broadcasted for ${userEmail}`);
    return;
  }

  authSocket.emit('error', {
    message: 'AI assistant is temporarily unavailable. Please try again.',
  });
};

const handleAiAssistantMessage = async (
  io: Server,
  authSocket: AuthenticatedSocket,
  userEmail: string,
  payload: ParsedMessagePayload,
): Promise<void> => {
  const question = stripAiChefMention(payload.content);
  if (question.length === 0) {
    authSocket.emit('error', { message: 'Message cannot be empty' });
    return;
  }

  let result;
  try {
    result = await generateAssistantReply(question, authSocket.userId as string);
  } catch (error) {
    logger.error(`AI assistant request failed for ${userEmail}`, error);
    await emitAssistantFallbackOrError(io, authSocket, userEmail, payload.assistantFallback);
    return;
  }

  const { textReply, recipe } = result;
  if (!textReply && !recipe) {
    logger.warn(`AI assistant returned an empty reply for ${userEmail}`);
    await emitAssistantFallbackOrError(io, authSocket, userEmail, payload.assistantFallback);
    return;
  }

  if (textReply) {
    const savedTextMessage = await saveMessage('ai-chef', {
      content: textReply,
      messageType: 'ai-assistant',
    });
    io.to(COMMUNITY_ROOM).emit('new_message', savedTextMessage);
    logger.info(`🤖 AI assistant text reply broadcasted for ${userEmail}`);
  }

  if (recipe) {
    const savedRecipeMessage = await saveMessage('ai-chef', {
      content: recipe.title || 'Created Recipe',
      messageType: 'recipePreview',
      metadata: recipe,
    });
    io.to(COMMUNITY_ROOM).emit('new_message', savedRecipeMessage);
    logger.info(`🤖 AI assistant recipe preview broadcasted for ${userEmail}`);
  }
};

export const registerChatSocketHandlers = (io: Server): void => {
  io.on('connection', async (socket: Socket) => {
    const authSocket = socket as AuthenticatedSocket;

    const isAuthenticated = await verifySocketAuth(authSocket);
    if (!isAuthenticated) {
      logger.warn(`Unauthorized connection attempt: ${socket.id}`);
      socket.disconnect(true);
      return;
    }

    const userEmail = authSocket.userEmail || 'unknown';
    logger.info(`✓ User connected: ${userEmail}`);

    authSocket.join(COMMUNITY_ROOM);

    try {
      const recentMessages = await getRecentMessages(50);
      authSocket.emit('message_history', recentMessages);
    } catch (error) {
      logger.error(`Failed to send message history to ${userEmail}`, error);
      authSocket.emit('error', { message: 'Failed to load message history' });
    }

    io.to(COMMUNITY_ROOM).emit('user_joined', {
      userId: authSocket.userId,
      email: authSocket.userEmail,
      timestamp: new Date(),
    });

    authSocket.on('send_message', async (data: unknown) => {
      try {
        const { payload, error } = parseSendMessagePayload(data);
        if (error || !payload) {
          authSocket.emit('error', { message: error ?? 'Invalid message payload' });
          return;
        }

        if (payload.messageType === 'ai-assistant') {
          await handleAiAssistantMessage(io, authSocket, userEmail, payload);
          return;
        }

        const savedMessage = await saveMessage(authSocket.userId as string, {
          content: payload.content,
          messageType: payload.messageType,
          recipeId: payload.messageType === 'recipe' ? payload.recipeId : null,
        });

        io.to(COMMUNITY_ROOM).emit('new_message', savedMessage);

        const contentPreview = payload.content.length > 50
          ? `${payload.content.substring(0, 50)}...`
          : payload.content;
        logger.info(`💬 ${payload.messageType.toUpperCase()} message from ${userEmail}: "${contentPreview}"`);
      } catch (error) {
        logger.error(`Failed to process message from ${userEmail}`, error);
        authSocket.emit('error', { message: 'Failed to process message' });
      }
    });

    authSocket.on('disconnect', () => {
      logger.info(`✗ User disconnected: ${userEmail}`);
      io.to(COMMUNITY_ROOM).emit('user_left', {
        userId: authSocket.userId,
        timestamp: new Date(),
      });
    });

    authSocket.on('error', (error: unknown) => {
      logger.error(`Socket error for ${userEmail}`, error);
    });
  });
};
