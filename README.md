# AI Lead Qualification & Booking Agent

![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)
![n8n](https://img.shields.io/badge/n8n-workflows-orange.svg)
![Make.com](https://img.shields.io/badge/Make.com-blueprint-purple.svg)
![Zapier](https://img.shields.io/badge/Zapier-design-ff4a00.svg)
![Response time](https://img.shields.io/badge/response-%3C60s-brightgreen.svg)

**Every lead answered in under 60 seconds, qualified by AI, and booked onto your calendar — 24/7, on autopilot.**

## The problem

Businesses lose 30–50% of enquiries to slow follow-up. A lead answered in 5 minutes is up to 21x more likely to convert than one answered in 30 — yet most teams reply in hours, and never after hours. Hot leads go cold while inboxes sit unread.

## The solution

This agent captures leads from your website, Meta Lead Ads, WhatsApp and email; cleans and enriches them; scores each one with an LLM against your ideal customer profile; replies personally in the lead's own language within a minute; books qualified leads onto your calendar; syncs everything to your CRM; and alerts your sales team on Slack the moment a hot lead lands. One config file adapts it to any niche — real estate, dental/medical clinics, SaaS, solar, coaching, agencies.

## Features

- **Multi-channel capture** — website forms, Facebook/Instagram Lead Ads, WhatsApp/Twilio, email-to-lead, one unified pipeline
- **Validation & de-duplication** — spam/honeypot/disposable checks, deterministic lead IDs, CRM lookup so nobody gets double-replied
- **Enrichment** — Apollo → Hunter fallback, company-website summary, language + timezone detection
- **AI scoring** — strict-JSON LLM scoring (0–100) with pain points, summary and drafted replies; retry + rules-based fallback so no lead is ever dropped
- **Smart routing** — HOT: instant reply + booking link + Slack alert + CRM deal + round-robin rep. WARM: 4-email nurture (Day 0/2/5/10) that stops on reply/booking. COLD: polite reply + newsletter tag
- **Booking lifecycle** — prefilled Calendly/Cal.com links, booking webhooks, 24h/72h reminders, no-show rescheduling
- **CRM sync** — HubSpot primary; Pipedrive and Google Sheets branches included; every AI decision logged for audit
- **Alerts & digest** — formatted Slack/Telegram hot-lead cards; daily 09:00 digest with conversion + response-time stats
- **Production hardening** — global error workflow with retry queue, prompt-injection resistance, GDPR-friendly consent handling, no secrets in code
- **Three platforms** — n8n (primary, 4 importable workflows), Make.com blueprint, Zapier build sheet
- **Premium add-ons** — AI voice follow-up calls (Vapi/Retell), Next.js/Looker dashboard, reply A/B testing
- **Full sales kit** — onboarding questionnaire, 3-tier proposal, demo script, outreach templates, ROI calculator, SLA + handover checklist

## Architecture

```mermaid
flowchart LR
    A[Website / Meta / WhatsApp / Email] --> B[Normalize + Validate]
    B --> C[Enrich]
    C --> D[AI Scoring]
    D --> E{Router}
    E -->|HOT| F[Reply + Booking + Slack + Deal]
    E -->|WARM| G[Nurture Day 0/2/5/10]
    E -->|COLD| H[Polite reply + tag]
    F --> I[CRM Sync]
    G --> I
    H --> I
    I --> J[Daily Digest]
```

Full diagram, data flow, scalability and failure modes: [`docs/architecture.md`](docs/architecture.md).

## Quick start (under 10 minutes to first test lead)

1. **Import** the 4 workflows from `workflows/n8n/` into n8n (error handler first — see `workflows/n8n/README-n8n.md`).
2. **Configure:** edit `client-config.json` (company, offer, ICP, reps, booking link) and set it as the `CLIENT_CONFIG_JSON` env var; fill `.env` from `.env.example`.
3. **Connect:** attach Gmail, Google Sheets and Slack credentials; create the sheet tabs + HubSpot properties from `docs/setup-guide.md`.
4. **Activate** all four workflows.
5. **Test:** run `N8N_WEBHOOK_URL="https://your-n8n/webhook/lead" ./tests/test-webhook.sh` and verify against `tests/expected-outputs.md`.

Detailed walkthrough: [`docs/setup-guide.md`](docs/setup-guide.md). Hands-on runbook with Docker deployment, sheet templates and an import script: [`docs/implementation-guide.md`](docs/implementation-guide.md) + [`deploy/`](deploy/).

## Required credentials

| Service | What for | Where it goes |
|---|---|---|
| OpenAI *or* Anthropic | Scoring + reply drafting | `OPENAI_API_KEY` / `ANTHROPIC_API_KEY` env |
| HubSpot (or Pipedrive) | CRM sync | `HUBSPOT_TOKEN` / `PIPEDRIVE_API_TOKEN` env |
| Apollo / Hunter (optional) | Enrichment | `APOLLO_API_KEY` / `HUNTER_API_KEY` env |
| Gmail | Email capture + replies | n8n Gmail credential |
| Google Sheets | Logging, follow-ups, retry queue | n8n Sheets credential + `GOOGLE_SHEET_ID` |
| Slack (or Telegram) | Hot-lead + error alerts | n8n Slack credential |
| Calendly / Cal.com | Booking | Webhooks → workflow 02 |
| WhatsApp Cloud API / Twilio (optional) | WhatsApp replies | `WHATSAPP_*` env |
| Meta Lead Ads (optional) | Lead Ads capture | n8n Facebook credential |
| Supabase (optional) | Dashboard data | `SUPABASE_*` env |

## Configuration

One file per client: [`client-config.json`](client-config.json) — company, offer, ICP, niche, tone, scoring thresholds, LLM models, CRM choice, booking tool, languages, Slack channels, sales reps, nurture cadence. Niche presets live in `config/niches/` (real estate, dental, SaaS, solar, coaching). Changing a client = editing this file only.

## Screenshots

> _Placeholders — replace with your deployment screenshots before publishing:_
> - `docs/screenshots/workflow-main.png` — n8n canvas, Stages A–H
> - `docs/screenshots/slack-hot-lead.png` — Slack hot-lead card
> - `docs/screenshots/crm-contact.png` — HubSpot contact with AI score + summary
> - `docs/screenshots/dashboard.png` — leads dashboard

## Demo video

> _Placeholder — record with the script in `sales/demo-video-script.md` (90 seconds) and link it here._

## Repository structure

```
ai-lead-qualification-agent/
├── README.md
├── LICENSE (MIT)
├── .env.example
├── client-config.json
├── config/niches/          # real-estate, dental, saas, solar, coaching presets
├── workflows/
│   ├── n8n/                # 4 importable workflows (112-node main)
│   ├── make/               # blueprint JSON + guide
│   └── zapier/             # step-by-step Zap design
├── prompts/                # scoring, replies, nurture, objections, website summary
├── sample-data/            # 20 test leads (HOT/WARM/COLD/SPAM, 5 languages)
├── tests/                  # curl script, Postman collection, expected outputs, QA checklist
├── docs/                   # architecture, setup guide, troubleshooting, pricing playbook
├── addons/                 # voice follow-up, dashboard, A/B testing
└── sales/                  # questionnaire, proposal, demo script, outreach, ROI, SLA
```

## Roadmap

- [ ] Instagram DM capture channel
- [ ] Native HubSpot/Pipedrive node variants (currently API-HTTP for portability)
- [ ] Voice add-on: Retell-first template + call-quality scoring
- [ ] Multi-language nurture packs (ES/AR/UR pre-written sequences)
- [ ] One-click client installer script (n8n API import + env setup)

## License

MIT — see [`LICENSE`](LICENSE). Use it, sell it, build on it.

---

*Built by [Hamid Raza](https://github.com/hamidraza-bot) — AI Automation Engineer (n8n · AI Agents · Chatbots). Need this deployed for your business? See the proposal tiers in `sales/proposal-template.md`.*
