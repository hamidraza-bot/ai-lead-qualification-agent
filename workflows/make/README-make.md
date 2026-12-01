# Make.com Version — Setup Guide

The Make.com build mirrors the n8n main workflow stage-for-stage. The machine-readable structure is in [`make-blueprint.json`](make-blueprint.json): 14 modules in the main scenario plus 3 supporting scenarios (Booking Listener, Daily Digest, Error handling via Make's error handlers).

## Import

1. Make → **Scenarios → Create a new scenario → Import Blueprint** (the `...` menu) and upload `make-blueprint.json`.
2. Reconnect every connection Make asks for (webhooks, Gmail, HubSpot, Slack, Sheets). Blueprints never carry credentials — this is expected.
3. Paste your `client-config.json` values into the scoring module's system prompt (company, offer, ICP, tone, thresholds) and into the Slack/Gmail modules. Make has no single config file; the config lives in the scenario's modules. Keep a copy of the filled values in your client folder.
4. Create the Google Sheet with tabs: `leads_crm`, `execution_log`, `spam_log`, `booking_followups`, `nurture_state`, `booking_events`, `error_log`, `retry_queue` (headers in `docs/setup-guide.md`).
5. Turn the scenario ON, then run the test leads from `tests/` against the webhook URL.

## Module-by-module notes

| # | Module | Key settings |
|---|---|---|
| 1 | Custom Webhook | Name it `lead-agent-website`; copy URL to your form |
| 5 | Set Variables (Normalize) | Builds `lead_id` with `sha256(lower(email); phone; source; date)` — same idempotency idea as n8n |
| 6 | Router (Validation) | Spam route filter: honeypot not empty OR disposable domain OR email fails regex. Use Make's text functions; keep the disposable list short (top 15 domains from the n8n Validate node) |
| 7 | HubSpot Search | Dedupe: search by email; store `existing_contact_id` |
| 8–9 | Apollo → Hunter | Error handler = **Ignore** on both, so enrichment can never block a reply |
| 10–11 | OpenAI + Parse JSON | JSON mode on. Error handler on Parse = route to fallback (module 12) |
| 12 | Fallback scoring | Function-based rules score (urgency/budget/company signals) |
| 13 | Smart Router | Three routes with filters `score >= 70`, `score >= 40`, else. HOT route drafts the reply with the stronger model first |
| 14 | Sheets log | Every AI decision logged, same columns as n8n |

## Production pattern for nurture (important)

Make executions cannot pause for 2–5 days. Do **not** use Sleep modules for the Day 2/5/10 emails in production. Instead:

1. The WARM route sends Day 0 and writes a row to `nurture_state` (`lead_id, email, step=0, next_due=+2 days, stopped=no`).
2. A separate **Nurture Sender** scenario runs daily at 09:30: reads `nurture_state` rows where `next_due <= today` and `stopped=no`, checks HubSpot stage, sends the matching email, increments `step`, sets the next due date (+3, then +5 days).
3. The Booking Listener scenario sets `stopped=yes` on booking; a reply sets `stopped=yes` via the Gmail watch in the main scenario.

This is the exact equivalent of the n8n Wait-node chain, adapted to Make's execution model.

## Differences from n8n (summary)

- **No Code nodes** → logic via functions; hashing/validation is simpler but less flexible.
- **No static data** → idempotency and round-robin counters live in Sheets/Data Stores.
- **Per-operation pricing** → ~12–18 operations/lead; at 1,000 leads/day budget accordingly (see `docs/pricing-playbook.md`).
- **Error handling** → per-module error handlers (Retry ×3 for LLM/CRM, Ignore for enrichment) + incomplete-execution storage; alert the admin channel from the error route.
- **Config** → values are pasted into modules, not read from one file. Document every value you paste per client.

## When to choose Make over n8n

Choose Make when the client already pays for Make, wants zero server maintenance, and lead volume is under ~300/day. Choose n8n (primary build) for self-hosting/data-residency, high volume, or when the client wants the Wait-node nurture and full Code-node control.
