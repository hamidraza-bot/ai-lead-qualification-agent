import { createClient } from '@supabase/supabase-js';

const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
const anonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;

if (!url || !anonKey) {
  throw new Error('Set NEXT_PUBLIC_SUPABASE_URL and NEXT_PUBLIC_SUPABASE_ANON_KEY in .env.local');
}

export const supabase = createClient(url, anonKey);

export interface LeadExecution {
  lead_id: string;
  timestamp: string;
  source: string | null;
  email: string | null;
  name: string | null;
  company: string | null;
  score: number | null;
  intent: string | null;
  route: 'HOT' | 'WARM' | 'COLD' | null;
  scored_by: string | null;
  summary: string | null;
  assigned_rep: string | null;
  response_time_ms: number | null;
  booked: boolean | null;
}
