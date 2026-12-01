# Practical Implementation Guide — From Zero to First Booked Lead

This is the hands-on runbook. Follow it top to bottom; each phase ends with a check you can see with your own eyes. Total time: **~2 hours** for a first deployment (most of it account setup), **~45 minutes** for each additional client once your n8n is running.

## Phase 0 — Accounts checklist (15 min)

Create/confirm these before touching n8n. Tick them off:

- [ ] **OpenAI** account + API key with billing enabled (or Anthropic). $5 credit is enough to start.
- [ ] **HubSpot** free account (or Pipedrive). You will create a Private App token in Phase 3.
- [ ] **Google** account for Sheets + the sending Gmail inbox.
- [ ] **Slack** workspace with channels `#hot-leads` and `#automation-alerts`.
- [ ] **Calendly** (or Cal.com) with one event type, e.g. "Consultation — 15 min".
- [ ] Optional: Apollo/Hunter (enrichment), WhatsApp Business number, Meta page (Lead Ads).

> Keys go only into n8n env/credentials. Never paste a key into chat, email or a doc.

## Phase 1 — Run n8n (10 min)

**Option A — Docker (recommended, client data stays on your server):**

```bash
cd deploy
cp .env.example .env
# edit .env: POSTGRES_PASSWORD, N8N_ENCRYPTION_KEY (openssl rand -hex 24), WEBHOOK_URL
docker compose up -d
docker compose ps        # postgres, redis, n8n, n8n-worker all running
```

Open `http://localhost:5678`, create the owner account. For production, put HTTPS in front (Caddy is two lines) and set `WEBHOOK_URL=https://n8n.yourdomain.com/` — Calendly, Meta and WhatsApp can only call public HTTPS URLs.

**Option B — n8n Cloud:** create the workspace, then set the same env values in the workspace settings. Everything else in this guide is identical.

**Check:** you can log in to n8n and see an empty workflows list.

## Phase 2 — Google Sheet in 3 minutes

1. Create a blank Google Sheet named `AI Lead Agent — <Client>`.
2. For each file in `deploy/sheets/`, create a tab with the same name and import the CSV (File → Import → Upload → *Insert new sheet*), or paste the header row manually. 9 tabs: `leads_crm`, `execution_log`, `spam_log`, `booking_followups`, `nurture_state`, `booking_events`, `error_log`, `retry_queue`, `voice_calls`.
3. Copy the Sheet ID from the URL into `GOOGLE_SHEET_ID` in `.env`, restart n8n (`docker compose up -d`).

**Check:** 9 tabs exist, row 1 of each has headers, no extra blank tabs matter.

## Phase 3 — HubSpot in 5 minutes

1. Settings → Properties → Contact properties → create 8 single-line text properties: `ai_score`, `ai_summary`, `ai_pain_points`, `lead_source`, `ai_recommended_action`, `next_action`, `ai_scored_by`, `lead_language`.
2. Settings → Integrations → Private Apps → create app `AI Lead Agent`, scopes: contacts read/write, deals read/write. Copy the token → `HUBSPOT_TOKEN` in `.env`.
3. Note your pipeline + stage IDs (Settings → Objects → Deals → Pipelines) for the config.

*Sheets-only client?* Skip this phase, set `crm.provider: "sheets"`.

## Phase 4 — Import the workflows (5 min)

**Scripted (fast):** n8n → Settings → n8n API → create key, then:

```bash
N8N_BASE_URL="https://n8n.yourdomain.com" N8N_API_KEY="..." ./deploy/import-workflows.sh
```

**Manual:** Workflows → Import from File × 4 (04 first). Either way, finish with:

1. Workflow 01 → Settings → **Error Workflow** = *AI Lead Agent — Error Handler*.
2. Attach credentials where highlighted: **Gmail**, **Google Sheets**, **Slack** (invite the Slack bot to both channels).
3. Workflow 03 → Settings → timezone = client's timezone.
4. Activate 04 (script does it), leave 01–03 off until Phase 6.

**Check:** workflow 01 opens with 112 nodes and sticky notes for Stages A–H; no red credential warnings remain after attaching.

## Phase 5 — Configure the client (10 min)

1. Copy the closest preset: `cp config/niches/dental-clinic.json client-config.json` (or real-estate / saas / solar / coaching).
2. Edit exactly these fields: `company_name`, `offer`, `icp`, `tone`, `booking.base_url`, `sales_reps[]` (name/email/booking link), `notifications.slack_channel`, `timezone`, `crm.hubspot_deal_stage_new`.
3. Put the file's contents (one line) into `CLIENT_CONFIG_JSON` in `.env`; restart n8n. Fill the remaining env keys (OpenAI, HubSpot, Sheet ID, booking URL).

**Worked example — switching the demo from dental to real estate:** change `niche` to `real_estate`, `offer` to "Free listing-readiness valuation (15 min)", `icp` to your brokerage profile, reps to your agents. Nothing else changes — prompts, thresholds and routing read the config. That is the whole point of the design.

## Phase 6 — First test lead: watch it work (10 min)

Activate workflows 01, 02, 03. Send sample lead #1 with your own test inbox substituted:

```bash
curl -X POST "https://n8n.yourdomain.com/webhook/lead" -H 'Content-Type: application/json' -d '{
  "name":"Sarah Mitchell","email":"YOUR-TEST-INBOX@example.com","phone":"+14155550132",
  "company":"BrightPath Dental Group",
  "message":"We run two dental locations and our hygiene schedule is half empty. Budget approved, need help urgently.",
  "consent_marketing":true}'
```

**What you should see, minute by minute:**

| Time | Where | What |
|---|---|---|
| ~5s | n8n Executions | Execution running; Normalize → Validate → Enrich nodes green |
| ~20s | n8n | AI Scoring returns JSON, score 80+; Smart Router takes HOT output |
| <60s | Your test inbox | Personalized reply with booking link (and WhatsApp if configured) |
| <60s | Slack `#hot-leads` | 🔥 card: score, summary, pain points, assigned rep |
| <90s | HubSpot | Contact created with `ai_score`, `ai_summary`; deal created |
| <90s | Sheet `execution_log` | Row with route HOT and `response_time_ms` under 60,000 |

Then run the full suite: `./tests/test-webhook.sh` (20 leads) and verify against `tests/expected-outputs.md`. Finish with the failure tests in `tests/QA-CHECKLIST.md` — especially: resend lead #1 (must be suppressed), break the LLM key (must still reply via fallback), book the meeting (CRM must flip to Meeting Booked and nurture must stop).

**Check:** all 20 routes match expected outputs; no test fails silently.

## Phase 7 — Connect live channels, one at a time (20 min)

Go live channel by channel, testing after each:

1. **Website form** → POST to `/webhook/lead`. Add the hidden honeypot field `website_url_hp` and a consent checkbox. Submit a real test from the live site.
2. **Booking webhooks** → Calendly/Cal.com → `/webhook/booking-calendly` (or `-calcom`). Book a test meeting; watch CRM + Slack update.
3. **Email** → Gmail label `leads` on the sales inbox; send a test email.
4. **WhatsApp** → Twilio/Cloud webhook → `/webhook/whatsapp-inbound`; message your own number.
5. **Meta Lead Ads** → select page+form in the trigger; submit a test lead from Meta's testing tool.

**Check:** each channel produces an `execution_log` row with the correct `source`.

## Phase 8 — Daily operations (what "running" looks like)

- **Sales team:** works from Slack hot-lead cards + CRM. Rule: hot lead not booked in 15 minutes → human calls. The AI already replied; the human closes.
- **You (operator):** glance at `#automation-alerts` (errors) and the 09:00 digest daily. Weekly: check `retry_queue` is empty, fallback rate <2%, booking rate by score band; tune thresholds monthly.
- **Pause switch:** deactivate workflow 01 — leads queue at their sources and process on reactivation. Use it during client changes (new offer, new reps) after updating config.
- **Adding a client later:** new `client-config.json` + new Sheet + new HubSpot token + import workflows into a fresh n8n workspace (or duplicate with new env). ~45 minutes.

## Phase 9 — Client delivery flow

1. Sales call → ROI calculator with their numbers (`sales/roi-calculator.md`).
2. Proposal (`sales/proposal-template.md`) → signed → onboarding questionnaire (`sales/onboarding-questionnaire.md`).
3. Build: Phases 1–7 above with their config. QA checklist fully green.
4. Handover call (30 min): show a live lead end-to-end, train the team, agree the 30-day success metric.
5. Retainer: monthly tuning + report (`sales/maintenance-sla-handover.md`).

## Costs while running

LLM ≈ $2–$5 per 1,000 leads · enrichment optional (Apollo credits) · VPS $5–$20/mo flat · everything else free tiers. Price client retainers from `docs/pricing-playbook.md`, not from your costs.

## First-day issues (fast fixes)

| Symptom | Fix |
|---|---|
| Webhook 404 | Workflow 01 not active, or wrong URL (test vs production webhook path) |
| Reply never arrives | Check `spam_log` first, then Gmail credential, then Executions for the failing node |
| CRM empty but Slack fired | HubSpot properties missing → writes queue in `retry_queue`; create properties, wait 15 min |
| Booking doesn't stop nurture | Booking webhook URL wrong; check `booking_events` tab |
| Digest at wrong time | Workflow 03 timezone not set to client's |

Full list: `docs/troubleshooting.md`.
