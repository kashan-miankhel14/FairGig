import { createClient } from '@supabase/supabase-js'

// Keep builds and health checks runnable before deployment secrets are injected.
// Real values must be provided through NEXT_PUBLIC_* in every deployed environment.
const supabaseUrl = process.env.NEXT_PUBLIC_SUPABASE_URL || 'https://placeholder.supabase.co'
const supabaseAnonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY || 'placeholder-anon-key'

export const supabase = createClient(supabaseUrl, supabaseAnonKey)
