# n8n Workflows — Import Guide

| File | Nodes | Purpose |
|---|---|---|
| `01-main-lead-agent.json` | 112 | Stages A–H: capture → validate → dedupe → enrich → AI score → route → reply → CRM → alerts |
| `02-booking-listener.json` | 30 | Stage F: booking/cancel/no-show webhooks + hourly 24h/72h reminder poller |
| `03-daily-digest.json` | 7 | Stage H: 09:00 digest (set workflow timezone to the client's) |
| `04-error-handler.json` | 12 | Stage I: global error trigger → Slack admin alert → log → retry queue + 15-min replay poller |

## Import order

1. Import **04-error-handler** first, activate it, then set it as the **Error Workflow** in the main workflow's settings (Workflow Settings → Error Workflow).
2. Import **01**, **02**, **03**. Do not activate 01 until credentials + env vars are set (see `docs/setup-guide.md`).
3. Set environment variables from `.env.example`, including `CLIENT_CONFIG_JSON` = the full contents of `client-config.json` on one line.
4. Attach credentials where n8n prompts: Gmail (trigger + send), Google Sheets, Slack, Telegram (optional), Facebook Lead Ads (optional).
5. Create the Google Sheet tabs listed in the setup guide, activate all four workflows, and fire the test leads (`tests/test-webhook.sh`).

## Conventions used in these workflows

- **Envelope pattern:** one item carries `{lead, config, enrichment, ai, crm, …}` through the flow. Nodes whose output replaces the item (Gmail, Sheets, HTTP) are followed by a `Restore Context (…) ` Code node or a `Merge …` Code node that re-attaches the envelope. Do not delete these nodes.
- **Expressions** use standard n8n syntax (`{{ $json.lead.email }}`, `{{ $env.OPENAI_API_KEY }}`). Secrets come only from env/credentials — the JSON contains no secret values.
- **Error handling:** HTTP nodes retry 3× with 2s backoff. Enrichment/scrape nodes use *continue on error* (graceful fallback). LLM nodes route errors into the parser, which triggers the repair-retry and then the rules-based fallback. CRM failures write to `retry_queue`.
- **Sticky notes** mark Stages A–I on the canvas. Node names are descriptive and stable — the QA checklist and troubleshooting guide reference them by name.

## Verifying your import

After import, the main workflow should show 112 nodes. Run one hot test lead (sample #1) with the workflow in test mode and confirm: reply email arrives, a HubSpot contact + deal appear, the Slack card posts, and `execution_log` gains a `processed` row with `response_time_ms` under 60,000.
