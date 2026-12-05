import prisma from '../lib/prismaClient';
import { getSupabaseClient } from '../lib/supabaseClient';
import logger from '../lib/logger';
import { AppError } from '../utils/errors';

const normalizeEmail = (email: string): string => email.trim().toLowerCase();

export interface RegisterInput {
  email: string;
  password: string;
  fullName: string;
}

export interface LoginInput {
  email: string;
  password: string;
}

export const checkEmailExists = async (email: string): Promise<{ exists: boolean }> => {
  const normalized = normalizeEmail(email);

  const existingUser = await prisma.user.findUnique({
    where: {
      email: normalized,
    },
    select: {
      id: true,
    },
  });

  return { exists: existingUser != null };
};

export const registerUser = async ({ email, password, fullName }: RegisterInput) => {
  const normalizedEmail = normalizeEmail(email);
  const supabase = getSupabaseClient();

  const { data, error } = await supabase.auth.signUp({
    email: normalizedEmail,
    password,
    options: {
      data: {
        display_name: fullName,
        fullName,
      },
    },
  });

  if (error) {
    throw new AppError(400, error.message);
  }

  const supabaseUser = data.user;
  if (!supabaseUser) {
    // Can happen if sign up is blocked by settings.
    throw new AppError(400, 'Signup failed');
  }

  const normalizedSupabaseEmail = normalizeEmail(
    supabaseUser.email ?? normalizedEmail,
  );

  await prisma.user.upsert({
    where: { authId: supabaseUser.id },
    update: {
      email: normalizedSupabaseEmail,
      fullName,
      displayName: fullName,
    },
    create: {
      authId: supabaseUser.id,
      email: normalizedSupabaseEmail,
      fullName,
      displayName: fullName,
    },
  });

  logger.info(`New user registered: ${fullName} (${normalizedSupabaseEmail})`);

  // Session may be null when email confirmation is required.
  return {
    user: {
      id: supabaseUser.id,
      email: supabaseUser.email,
      fullName,
      displayName: fullName,
    },
    access_token: data.session?.access_token ?? null,
    refresh_token: data.session?.refresh_token ?? null,
  };
};

export const loginUser = async ({ email, password }: LoginInput) => {
  const normalizedEmail = normalizeEmail(email);
  const supabase = getSupabaseClient();

  const { data, error } = await supabase.auth.signInWithPassword({
    email: normalizedEmail,
    password,
  });

  if (error) {
    throw new AppError(401, error.message);
  }

  if (!data.session?.access_token) {
    throw new AppError(401, 'Login failed');
  }

  const supabaseUserId = data.user?.id;
  let user = null;
  if (supabaseUserId) {
    const synchronizedEmail = normalizeEmail(data.user?.email ?? normalizedEmail);
    const synchronizedFullName =
      typeof data.user?.user_metadata?.fullName === 'string' &&
      data.user.user_metadata.fullName.trim().length > 0
        ? data.user.user_metadata.fullName.trim()
        : undefined;

    user = await prisma.user.upsert({
      where: { authId: supabaseUserId },
      update: {
        email: synchronizedEmail,
      },
      create: {
        authId: supabaseUserId,
        email: synchronizedEmail,
        fullName: synchronizedFullName ?? normalizedEmail,
        displayName: synchronizedFullName ?? normalizedEmail,
      },
    });
  }

  return {
    access_token: data.session.access_token,
    refresh_token: data.session.refresh_token,
    user: user
      ? {
          id: user.id,
          email: user.email,
          fullName: user.fullName,
          displayName: (user as { displayName?: string | null }).displayName,
        }
      : null,
  };
};

export const refreshUserSession = async (refreshToken: string) => {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.auth.refreshSession({
    refresh_token: refreshToken,
  });

  if (error || !data.session?.access_token || !data.session?.refresh_token) {
    throw new AppError(401, error?.message ?? 'Invalid or expired refresh token');
  }

  return {
    access_token: data.session.access_token,
    refresh_token: data.session.refresh_token,
  };
};
