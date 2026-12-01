# Premium Add-on: Leads Dashboard

Two options — pick per client:

## Option A — Next.js + Supabase (this folder)

A small live dashboard: leads by route (HOT/WARM/COLD), conversion rate (booked ÷ leads), average AI response time, leads by source, and the latest hot leads table. Reads from the Supabase `lead_executions` table that the main workflow writes when `logging.supabase_enabled: true`.

**Setup**

1. Create the table: run `supabase-schema.sql` in the Supabase SQL editor.
2. Set `SUPABASE_URL` + `SUPABASE_SERVICE_KEY` in n8n and `logging.supabase_enabled: true` in `client-config.json`.
3. `cp .env.example .env.local`, fill the Supabase URL + anon key, then:
   ```bash
   npm install
   npm run dev        # http://localhost:3000
   ```
4. Deploy to Vercel (or any Node host): set the same env vars, deploy. Add your client's branding in `app/page.tsx` (company name + accent color).
5. Protect it: put the deployment behind Vercel password protection or Supabase Auth before sharing the URL with a client. The anon key + RLS read policy in the schema assume a private deployment.

## Option B — Google Looker Studio (zero code)

For clients who live in Google Sheets logging:

1. Looker Studio → Create → Data source → Google Sheets → your `execution_log` tab.
2. Add scorecards: total leads (`lead_id` count), HOT count (filter `route=HOT`), average `response_time_ms` ÷ 1000.
3. Add a bar chart: leads by `route`; a time series: leads per day (`timestamp`); a table: latest HOT leads (`name, company, score, summary`).
4. Conversion rate needs bookings: blend `booking_events` (count where `event_type=booked`) ÷ leads. Or add a `booked` column to `execution_log` updated by the booking listener.
5. Share the report link with the client (view-only).

## Metrics that matter (and how to read them)

| Metric | Healthy sign | If it's off |
|---|---|---|
| Avg response time | < 60s | Check LLM latency, enrichment timeouts (architecture §5) |
| HOT rate | 15–35% of leads | Too high → thresholds too loose or ICP too broad; too low → ads/form targeting |
| Booked ÷ HOT | > 40% | Low → booking link friction, reminder timing, or reply quality (try A/B add-on) |
| Rules-fallback % | < 2% | High → LLM provider issues; check error_log |
| Duplicate-suppressed count | Small but non-zero | Zero forever → forms may be double-firing without idempotency hitting; verify lead_id |

## Pricing guidance

Setup $250–$500 as an add-on; bundle into Pro tier. Looker Studio version: $100–$200 setup, no hosting cost.
