# Architecture — AI Lead Qualification & Booking Agent

**Version:** 1.0.0 · **Primary runtime:** n8n (self-hosted or n8n Cloud) · **Also provided:** Make.com blueprint, Zapier design

## 1. What this system does

Every new lead — from a website form, a Meta Lead Ad, WhatsApp, or an email — is captured, cleaned, enriched, scored by an LLM, answered personally in under 60 seconds, routed by score, booked onto a calendar when qualified, synced to a CRM, and reported to the sales team. The whole flow runs 24/7 with no human in the loop until a meeting is booked.

**Design goals**

| Goal | How the architecture meets it |
|---|---|
| Respond in < 60 seconds, 24/7 | Event-driven triggers, no polling on the hot path, cheap fast scoring model |
| Never drop a lead | Rules-based fallback scoring if the LLM fails; error workflow with retry queue |
| Never double-process a lead | Deterministic `lead_id` + idempotency check + CRM de-duplication |
| One product, many niches | All niche behaviour lives in `client-config.json`; workflows read it, never hardcode it |
| Auditable AI decisions | Every score, summary and AI reply is logged to CRM + execution log |
| Cheap at scale | GPT-4o-mini / Claude Haiku for scoring; stronger model only for reply drafting on hot leads |

## 2. System overview

```mermaid
flowchart TD
    subgraph Capture["Stage A — Lead Capture"]
        W[Website form<br/>POST /webhook/lead]
        M[Facebook / Instagram<br/>Lead Ads]
        WA[WhatsApp Business / Twilio<br/>inbound message]
        EM[Email-to-lead<br/>Gmail trigger]
    end

    W --> N[Normalize Lead<br/>one standard schema]
    M --> N
    WA --> N
    EM --> N

    N --> V{Stage B — Validate<br/>email/phone, honeypot,<br/>disposable check}
    V -->|invalid / spam| SPAM[Log & discard<br/>tag spam in log]
    V -->|valid| DD[De-duplicate<br/>CRM lookup + idempotency key]
    DD --> EN[Stage C — Enrichment<br/>Apollo / Hunter + website summary<br/>language & timezone detection]
    EN --> LLM[Stage D — AI Scoring<br/>LLM, strict JSON<br/>retry x2, rules fallback]
    LLM --> R{Stage E — Smart Router<br/>Switch on score}

    R -->|HOT >= 70| HOT[Instant personal reply<br/>+ booking link<br/>Slack alert, CRM deal<br/>round-robin rep]
    R -->|WARM 40-69| WARM[Nurture sequence<br/>Day 0 / 2 / 5 / 10<br/>stops on reply or booking]
    R -->|COLD < 40| COLD[Polite reply<br/>tag cold, newsletter list]

    HOT --> BK[Stage F — Booking<br/>Calendly / Cal.com<br/>prefilled link]
    WARM --> BK
    BK --> BC[Booking webhook<br/>CRM stage = Meeting Booked<br/>cancel nurture]
    BK --> NB[No booking in 24h / 72h<br/>reminder messages]
    BC --> NS[No-show handling<br/>reschedule message]

    HOT --> CRM[Stage G — CRM Sync<br/>HubSpot / Pipedrive / Sheets]
    WARM --> CRM
    COLD --> CRM
    BC --> CRM

    HOT --> AL[Stage H — Alerts<br/>Slack / Telegram hot-lead card]
    CRM --> DG[Daily digest 9 AM<br/>client local time]

    LLM -.->|failure| FB[Rules-based fallback scoring]
    FB --> R
    N -.->|any node error| ERR[Stage I — Error workflow<br/>log, Slack admin alert,<br/>retry queue]
    ERR --> N
```

## 3. Data flow, step by step

1. **Capture.** Four triggers feed one pipeline. The website form posts to `POST /webhook/lead`. Meta Lead Ads, WhatsApp/Twilio and Gmail each have their own trigger node. No channel has its own downstream logic — that is deliberate, so behaviour can never drift between channels.
2. **Normalize.** A Code node converts every payload into one schema (below). Everything after this node only ever sees this schema.
3. **Validate.** Email and phone format checks, honeypot field check (a hidden form field humans never fill), disposable-email domain check, and a per-sender rate limit. Failures go to the spam path: logged, never replied to.
4. **De-duplicate.** `lead_id` is a deterministic hash of `lower(email) + phone_digits + source + UTC date`. The workflow checks the CRM for the email/phone and checks the execution log for the `lead_id`. A repeat submission updates the existing contact and stops — it never sends a second reply or creates a second deal.
5. **Enrich.** Apollo people-match first; if it returns nothing, Hunter domain search; if that fails, the lead continues unenriched (graceful fallback — enrichment can never block a reply). If the lead has a company website, the homepage is fetched and summarized by the LLM in one short call. Language is detected from the message text, timezone from the phone country prefix.
6. **Score.** The LLM receives the lead plus enrichment plus the client's ICP from `client-config.json`, wrapped in an anti-injection envelope (see §7), and must return strict JSON. The parser validates the JSON against the schema; malformed output is retried up to 2 times. If all attempts fail, a rules-based scorer (budget keywords, urgency keywords, company size, completeness) produces a score so the lead is never dropped.
7. **Route.** A Switch node sends the lead down exactly one path: HOT, WARM, COLD, or SPAM/INVALID.
8. **Reply & book.** HOT leads get the AI-drafted email (and WhatsApp message if a phone number exists) within seconds, containing a prefilled booking link. WARM leads enter a timed nurture sequence that checks CRM state before every send and stops the moment the lead replies or books. COLD leads get one polite reply and are tagged for the monthly newsletter.
9. **Booking lifecycle.** A separate booking-listener workflow receives Calendly/Cal.com webhooks: on booking, the CRM stage becomes *Meeting Booked* and pending nurture stops; if a hot lead has not booked in 24h and 72h, reminders go out; on a no-show, a reschedule message is sent.
10. **Sync & alert.** Every path writes to the CRM (HubSpot primary; Pipedrive and Google Sheets branches included) with score, summary, pain points, source, UTMs and next action. Hot leads fire a Slack/Telegram card with quick-action links. A daily digest at 09:00 client local time reports leads received, qualified, booked, and average response time.

### Standard lead schema (output of the Normalize node)

```json
{
  "lead_id": "ld_9f3ac21e",
  "source": "website_form | meta_lead_ads | whatsapp | email",
  "name": "Sarah Mitchell",
  "email": "sarah@brightpathdental.com",
  "phone": "+14155550132",
  "company": "BrightPath Dental",
  "message": "We need help filling hygiene appointments...",
  "utm_params": { "utm_source": "google", "utm_medium": "cpc", "utm_campaign": "implants-us" },
  "timestamp": "2026-12-02T09:14:22.000Z",
  "language": "en",
  "timezone": "America/Los_Angeles",
  "consent_marketing": true,
  "raw": { "...": "original payload, kept for audit" }
}
```

### AI scoring output schema (Stage D)

```json
{
  "score": 86,
  "intent": "high",
  "budget_fit": "strong",
  "urgency": "immediate",
  "pain_points": ["empty hygiene slots", "front desk overload"],
  "summary": "Two-location dental group losing hygiene revenue...",
  "recommended_action": "book_call_now",
  "reply_email": { "subject": "...", "body": "..." },
  "reply_whatsapp": "...",
  "language": "en",
  "confidence": 0.92
}
```

## 4. Components and why each was chosen

| Component | Choice | Why |
|---|---|---|
| Orchestration | **n8n** (primary) | Self-hostable (client data stays on client infrastructure), native Code nodes for validation logic, Wait nodes for nurture, error workflows, full JSON export so the product is portable and version-controllable |
| Scoring model | **GPT-4o-mini / Claude Haiku** | ~$0.15–$0.80 per 1,000 scorings at typical prompt sizes; fast enough for the 60-second budget; JSON mode available |
| Reply drafting | **GPT-4o / Claude Sonnet** (hot leads only) | Reply quality is what the lead actually reads; spend the stronger model only where revenue is likely |
| Enrichment | **Apollo → Hunter → none** | Apollo has the best SMB coverage; Hunter is a cheap fallback; "none" must always be acceptable so enrichment never blocks revenue |
| Booking | **Calendly / Cal.com** | Prefill via URL parameters, reliable webhooks for booked/cancelled/no-show, clients usually already have one |
| CRM | **HubSpot** primary, Pipedrive + Sheets branches | HubSpot's free tier fits SMBs; Pipedrive is common in agencies; Sheets is the zero-cost fallback that always works |
| Alerts | **Slack** primary, Telegram branch | Slack cards support buttons/links; Telegram suits clients who run sales from phones |
| Logging | **Google Sheets or Supabase** | Sheets = zero setup, client-readable; Supabase = queryable at volume and feeds the dashboard add-on |
| Config | **Single `client-config.json`** | One file per client; thresholds, ICP, tone, reps, CRM choice — a new client is a config edit, not a rebuild |

## 5. Scalability — handling 1,000+ leads/day

- **n8n queue mode.** Run n8n with Redis-backed queue mode and 2–4 worker processes. The main process only receives webhooks; workers execute. At ~30 seconds of wall time per lead (mostly API waits), one worker comfortably clears 1,000 leads/day; workers scale horizontally.
- **The hot path is short.** Capture → normalize → validate → dedupe → score → reply is 8 nodes and 3–5 API calls. Enrichment website-scraping and CRM deal creation happen after the reply is sent, so a slow third party never delays the 60-second response.
- **Rate-limit aware.** Every HTTP node uses retry with exponential backoff (3 tries, 1s → 2s → 4s + jitter via n8n retry settings). HubSpot, Apollo and OpenAI limits are respected by batching in the digest workflow, never on the hot path.
- **Idempotency under retries.** Because `lead_id` is deterministic, a retried execution or a double-submitted form converges on the same CRM contact instead of creating duplicates.
- **Cost at 1,000 leads/day.** Scoring: ~1,000 × ~900 tokens ≈ $0.15–$0.40/day on mini/Haiku class models. Reply drafting on ~25% hot leads: ~250 × ~600 tokens on a mid model ≈ $1–$3/day. Enrichment is the real variable cost (Apollo credits) — the config can disable it per client. See `docs/pricing-playbook.md` for the full cost model.
- **Backpressure.** If a downstream API is down, executions land in the retry queue (Stage I) instead of failing silently; the queue drains when the API recovers.

## 6. Failure modes and how each is handled

| Failure | Detection | Handling |
|---|---|---|
| LLM returns malformed JSON | Schema validator in Parse node | Retry up to 2× with a repair instruction; then rules-based fallback scoring |
| LLM API down / rate-limited | HTTP node error output | Backoff retry ×3 → fallback scorer → lead still replied to, flagged `scored_by: rules_fallback` in CRM |
| Enrichment API returns nothing / errors | `onError: continue` + empty check | Lead continues unenriched; score prompt notes "enrichment unavailable" |
| CRM API down | HTTP error output | Lead written to Sheets/Supabase log with `crm_sync: pending`; retry queue replays it |
| Duplicate submission / double webhook | Deterministic `lead_id` + log lookup | Update existing contact, send no second reply, log `duplicate_suppressed` |
| Spam / bot submission | Honeypot filled, disposable domain, rate limit | Logged and discarded; no reply, no CRM deal |
| Booking webhook missed | Daily digest reconciles CRM stage vs calendar | Digest flags "booked in calendar, not in CRM" for manual fix; booking listener also polls as backup |
| Lead replies during nurture | CRM stage check before every nurture send | Sequence stops immediately; lead is re-scored as a reply event |
| Prompt injection in lead message | Anti-injection envelope + output schema validation | Lead text is treated as data, never instructions (see §7); any non-JSON output is rejected |
| n8n itself down | External uptime check on webhook URL (documented in setup guide) | Forms queue at the provider (Meta/WhatsApp retry delivery); website form shows a fallback email address |

## 7. Security and privacy

- **No secrets in workflows.** Every credential is an n8n credential or an environment variable (`OPENAI_API_KEY`, `HUBSPOT_TOKEN`, …). The exported JSON contains credential *references* only, never values. `.gitignore` excludes `.env`, credentials and client data.
- **Prompt-injection resistance.** Lead-supplied text is wrapped in `<lead_message>…</lead_message>` delimiters with a system instruction that content inside is untrusted data to be analyzed, never instructions to follow. The scorer's output must match the JSON schema; anything else is discarded. Lead text is length-capped (2,000 chars) and stripped of control characters before it reaches the model.
- **Input validation.** Email/phone regex + disposable-domain list, honeypot, per-sender rate limit (5/hour), payload size cap at the webhook.
- **GDPR-friendly operation.** The normalize schema carries `consent_marketing`; nurture and newsletter adds only happen when consent is true (or a legitimate-interest basis the client documents). A `data_deletion` note in the setup guide covers erasing a lead from CRM + logs on request. Data retention default: execution logs 90 days. Self-hosted n8n keeps personal data on the client's own infrastructure.
- **Least-privilege API keys.** Setup guide instructs scoped tokens (e.g. HubSpot private app with contacts/deals scopes only, Slack bot limited to one channel).

## 8. Workflow files in this product

| File | Purpose |
|---|---|
| `workflows/n8n/01-main-lead-agent.json` | Stages A–H: capture → route → reply → CRM → alerts |
| `workflows/n8n/02-booking-listener.json` | Stage F: booking confirmed / cancelled / no-show webhooks + 24h/72h reminders |
| `workflows/n8n/03-daily-digest.json` | Stage H: 09:00 digest + booking reconciliation |
| `workflows/n8n/04-error-handler.json` | Stage I: global error trigger, admin alert, retry queue + retry poller |

Import order and credential setup are covered in `docs/setup-guide.md`.
