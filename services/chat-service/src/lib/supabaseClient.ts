import { createClient, SupabaseClient } from '@supabase/supabase-js';
import logger from './logger';

let supabase: SupabaseClient | null = null;

export const getSupabaseClient = (): SupabaseClient => {
  if (supabase) {
    return supabase;
  }

  const supabaseUrl = process.env.SUPABASE_URL || '';
  const supabaseAnonKey = process.env.SUPABASE_ANON_KEY || '';

  if (!supabaseUrl || !supabaseAnonKey) {
    logger.error('Supabase environment variables not configured');
    throw new Error('SUPABASE_URL and SUPABASE_ANON_KEY are required');
  }

  supabase = createClient(supabaseUrl, supabaseAnonKey);
  return supabase;
};
