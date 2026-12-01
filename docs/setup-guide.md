# Setup Guide — AI Lead Qualification & Booking Agent

Written so a non-technical client (or a new team member) can follow it. Total time: 45–90 minutes including accounts. The 10-minute quick start in the README assumes accounts already exist.

## What you need before starting

- An **n8n** instance (self-hosted recommended for client data; n8n Cloud works — set env vars in your host settings)
- **OpenAI** API key (or Anthropic) — billing enabled, ~$5 credit is plenty to start
- **HubSpot** account (free tier works) *or* Pipedrive *or* just Google Sheets
- A **Google** account for Sheets + Gmail sending
- **Slack** workspace with `#hot-leads` and `#automation-alerts` channels
- **Calendly** or **Cal.com** booking page
- Optional: Apollo/Hunter keys, WhatsApp Business number, Meta page for Lead Ads

> **Security rule:** API keys go only into n8n environment variables / credentials — never into chat, email, or the workflow JSON. Share keys with your automation engineer through your password manager or the platform's secure invite, never as plain text.

## Step 1 — Import the workflows (5 min)

1. In n8n: **Workflows → Import from File**, import `workflows/n8n/04-error-handler.json` first. Open it and toggle **Active**.
2. Import `01-main-lead-agent.json`, `02-booking-listener.json`, `03-daily-digest.json`.
3. Open workflow 01 → **Settings → Error Workflow** → select *AI Lead Agent — Error Handler*. Save.
4. In workflow 03 settings, set the **timezone** to the client's timezone (so the digest fires 09:00 client-local).

## Step 2 — Configure your client (10 min)

1. Copy the closest preset from `config/niches/` to `client-config.json` (or edit the shipped dental example).
2. Edit: `company_name`, `offer`, `icp`, `tone`, `booking.base_url`, `sales_reps` (name, email, personal booking link), `notifications.slack_channel`, `timezone`, `scoring` thresholds if needed.
3. Set the environment variable `CLIENT_CONFIG_JSON` to the file's contents (one line). On self-hosted n8n this goes in your `.env`/compose file; restart n8n after setting env vars.
4. Fill the remaining env vars from `.env.example` (`OPENAI_API_KEY`, `HUBSPOT_TOKEN`, `GOOGLE_SHEET_ID`, `BOOKING_BASE_URL`, `N8N_BASE_URL`, …).

## Step 3 — Google Sheet (10 min)

Create one spreadsheet, note its ID (the long string in the URL) as `GOOGLE_SHEET_ID`, and add these tabs with exactly these headers in row 1:

| Tab | Headers |
|---|---|
| `leads_crm` | lead_id, name, email, phone, company, score, summary, pain_points, source, stage, next_action, timestamp |
| `execution_log` | lead_id, timestamp, source, email, name, company, score, intent, route, scored_by, summary, crm_contact_id, crm_deal_id, assigned_rep, response_time_ms, status |
| `spam_log` | lead_id, timestamp, source, email, reasons, message_excerpt |
| `booking_followups` | lead_id, email, phone, name, route, created_at, reminder_24h_sent, reminder_72h_sent, booked, voice_call_due_at, voice_call_made |
| `nurture_state` | lead_id, email, step, stopped, started_at |
| `booking_events` | email, event_type, start_time, timestamp, action |
| `error_log` | timestamp, workflow, node, message, execution_id, payload_excerpt |
| `retry_queue` | lead_id, queued_at, attempts, status, payload, error |
| `voice_calls` (add-on) | lead_id, email, phone, call_id, placed_at, status, summary, next_action |

## Step 4 — HubSpot properties (5 min, skip for Sheets-only)

In HubSpot: **Settings → Properties → Contact properties**, create these single-line text properties: `ai_score`, `ai_summary`, `ai_pain_points`, `lead_source`, `ai_recommended_action`, `next_action`, `ai_scored_by`, `lead_language`. Create a **Private App** (Settings → Integrations → Private Apps) with scopes `crm.objects.contacts.read/write` and `crm.objects.deals.read/write`; its token is `HUBSPOT_TOKEN`.

*Pipedrive instead:* set `crm.provider: "pipedrive"` and `PIPEDRIVE_API_TOKEN`. *Sheets only:* set `crm.provider: "sheets"`.

## Step 5 — Credentials in n8n (10 min)

Open workflow 01; n8n highlights nodes missing credentials. Attach: **Gmail** (trigger + sends — use the sales inbox), **Google Sheets**, **Slack** (bot token, invite the bot to both channels), **Telegram** (only if `telegram_enabled`), **Facebook Lead Ads** (only if using Meta capture).

## Step 6 — Capture channels (10 min)

- **Website form:** point your form's webhook/action to `https://your-n8n/webhook/lead` (POST JSON: `name, email, phone, company, message`, plus hidden honeypot field `website_url_hp` and UTM fields if you use them).
- **Meta Lead Ads:** in the Facebook Lead Ads Trigger node, select your page + form. Meta requires app review for the `leadgen` webhook in production.
- **WhatsApp:** set your Twilio WhatsApp webhook (or WhatsApp Cloud API webhook) to `https://your-n8n/webhook/whatsapp-inbound`.
- **Email:** label incoming enquiries `leads` in Gmail (filter), or use a dedicated leads mailbox for the Gmail Trigger.

## Step 7 — Booking webhooks (5 min)

- **Calendly:** Settings → Integrations → Webhooks → add `https://your-n8n/webhook/booking-calendly`, subscribe to invitee created/canceled/no-show.
- **Cal.com:** Settings → Developer → Webhooks → add `https://your-n8n/webhook/booking-calcom` with booking created/cancelled/no-show/rescheduled events.

## Step 8 — Activate & test (10 min)

1. Activate workflows 01, 02, 03 (04 should already be active).
2. Replace the example emails in `sample-data/sample-leads.json` with inboxes you control.
3. Run: `N8N_WEBHOOK_URL="https://your-n8n/webhook/lead" ./tests/test-webhook.sh`
4. Verify every lead against `tests/expected-outputs.md`, then run the full `tests/QA-CHECKLIST.md` (including the failure tests).

## Step 9 — Go-live hardening

- **Uptime check:** add a free monitor (e.g. UptimeRobot) on your n8n webhook URL; alert the admin channel/email.
- **Queue mode (volume):** for 300+ leads/day, run n8n in queue mode with Redis + 2 workers (see architecture §5).
- **Data retention:** execution logs contain personal data. Default: delete sheet rows older than 90 days (monthly cleanup), and honour deletion requests by removing the contact from CRM + all sheet tabs.
- **Consent:** nurture/newsletter sends require `consent_marketing=true` from the form or a documented legitimate-interest basis. Add a consent checkbox to your form.
- **Pause switch:** to stop the agent instantly, deactivate workflow 01. Leads then wait at their source (forms/Meta retry delivery) until you reactivate.

## Cost expectations (per 1,000 leads)

| Item | Typical cost |
|---|---|
| Scoring (GPT-4o-mini / Haiku, ~900 tokens/lead) | $0.15 – $0.40 |
| Reply drafting (strong model, ~25% hot leads) | $1.50 – $3.50 |
| Website summaries (when enabled) | $0.10 – $0.30 |
| Enrichment (Apollo credits) | Varies — often the largest line; can be disabled per client |
| n8n self-hosted | Flat server cost (~$5–$20/mo VPS) |

Full pricing model: `docs/pricing-playbook.md`.
