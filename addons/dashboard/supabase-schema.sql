-- AI Lead Agent — dashboard data table (written by the n8n main workflow)
create table if not exists public.lead_executions (
  id bigint generated always as identity primary key,
  lead_id text not null,
  "timestamp" timestamptz not null default now(),
  source text,
  email text,
  name text,
  company text,
  score int,
  intent text,
  route text check (route in ('HOT','WARM','COLD')),
  scored_by text,
  summary text,
  crm_contact_id text,
  crm_deal_id text,
  assigned_rep text,
  response_time_ms int,
  ai_reply_email text,
  status text default 'processed',
  booked boolean default false
);

create index if not exists lead_executions_timestamp_idx on public.lead_executions ("timestamp" desc);
create index if not exists lead_executions_route_idx on public.lead_executions (route);
create index if not exists lead_executions_lead_id_idx on public.lead_executions (lead_id);

-- Row Level Security: dashboard reads with the anon key on a private deployment.
-- n8n writes with the service key (bypasses RLS). Tighten before any public exposure.
alter table public.lead_executions enable row level security;

create policy "dashboard read" on public.lead_executions
  for select to anon using (true);
