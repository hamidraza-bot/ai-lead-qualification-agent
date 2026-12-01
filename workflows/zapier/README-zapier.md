# Zapier Version — Step-by-Step Zap Design

Zapier cannot export/import Zap JSON the way n8n and Make can, so this document is the complete build sheet: every Zap, trigger, action, filter, path and field mapping needed to recreate the system. Build time: ~60–90 minutes for all Zaps.

## Architecture on Zapier: 5 Zaps

| Zap | Purpose |
|---|---|
| **Z1 — Lead Intake & Scoring** | Capture (webhook) → normalize → validate → dedupe → enrich → AI score |
| **Z2 — Hot Lead Actions** | Triggered by Z1's hot path (via webhook or CRM stage): reply, booking link, deal, Slack alert |
| **Z3 — Nurture Sender** | Daily scheduled Zap that sends Day 2/5/10 emails to due warm leads |
| **Z4 — Booking Listener** | Calendly/Cal.com webhook → CRM stage, stop nurture, no-show handling |
| **Z5 — Daily Digest** | 09:00 schedule → aggregate → Slack + email |

Meta Lead Ads and WhatsApp feed Z1 through their native Zapier triggers in two extra mini-Zaps (Z1a, Z1b) that POST to Z1's webhook, keeping one pipeline.

---

## Z1 — Lead Intake & Scoring

**Trigger:** Webhooks by Zapier → **Catch Hook**. Copy the URL; point the website form at it. (Z1a: Facebook Lead Ads → Webhooks POST to Z1. Z1b: Twilio/WhatsApp trigger → Webhooks POST to Z1. Email-to-lead: Gmail trigger with a `leads` label → POST to Z1.)

1. **Formatter → Text → Lowercase** on email; **Formatter → Numbers → Format Phone Number** on phone.
2. **Code by Zapier (JavaScript)** — normalize + validate + lead_id. Paste this (complete, working):

```javascript
const email = (inputData.email || '').toLowerCase().trim();
const phoneDigits = (inputData.phone || '').replace(/\D/g, '');
const source = inputData.source || 'website_form';
const message = (inputData.message || '').slice(0, 4000);
const DISPOSABLE = ['mailinator.com','tempmail.com','10minutemail.com','guerrillamail.com','yopmail.com','getnada.com','temp-mail.org','fakeinbox.com','maildrop.cc','trashmail.com'];
const domain = email.includes('@') ? email.split('@')[1] : '';
const reasons = [];
if (source !== 'whatsapp' && !/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email)) reasons.push('invalid_email');
if (DISPOSABLE.includes(domain)) reasons.push('disposable_email');
if (inputData.honeypot) reasons.push('honeypot_filled');
if (/(free\s*money|crypto\s*invest|viagra)/i.test(message)) reasons.push('spam_keywords');
function fnv(s){let h=0x811c9dc5;for(let i=0;i<s.length;i++){h^=s.charCodeAt(i);h=Math.imul(h,0x01000193)>>>0;}return h.toString(16).padStart(8,'0');}
const lead_id = 'ld_' + fnv(email + '|' + phoneDigits + '|' + source + '|' + new Date().toISOString().slice(0,10));
return { lead_id, is_valid: reasons.length === 0, reasons: reasons.join(','), email, phone_digits: phoneDigits, company_domain: domain && !['gmail.com','yahoo.com','hotmail.com','outlook.com'].includes(domain) ? domain : '' };
```

3. **Paths by Zapier:**
   - **Path A — SPAM/INVALID** (filter: `is_valid = false`): Google Sheets → Create Spreadsheet Row (`spam_log`). End.
   - **Path B — VALID** (filter: `is_valid = true`): continue below.
4. **HubSpot → Find Contact** by email (dedupe). Also **Google Sheets → Lookup Spreadsheet Row** in `execution_log` by `lead_id` (idempotency). Filter: continue only if no execution_log row exists for this `lead_id` today.
5. **Webhooks → POST** to Apollo `people/match` (header `X-Api-Key`). Error handling: Zapier continues on 4xx only if you enable "continue on error" via a follow-up Code step — simplest: wrap enrichment in its own path with a filter on the response status, and let the main path proceed regardless (enrichment is optional).
6. **OpenAI → Send Prompt** (or Webhooks POST to chat completions for JSON mode): model `gpt-4o-mini`, system + user prompts from `prompts/lead-scoring.md` with your `client-config.json` values pasted in. Parse the JSON with **Code by Zapier**:

```javascript
let ai = null, ok = false;
try {
  const raw = String(inputData.llm_response || '').replace(/```json|```/g, '').trim();
  ai = JSON.parse(raw.slice(raw.indexOf('{'), raw.lastIndexOf('}') + 1));
  ai.score = Math.max(0, Math.min(100, Math.round(ai.score)));
  ok = typeof ai.score === 'number' && ai.reply_email && !!ai.reply_email.body;
} catch (e) {}
if (!ok) { // rules fallback so no lead is dropped
  const t = ((inputData.message || '') + ' ' + (inputData.company || '')).toLowerCase();
  let s = 30;
  if (/(urgent|asap|today|this week)/.test(t)) s += 25;
  if (/(budget|price|quote|how much)/.test(t)) s += 15;
  if (inputData.company) s += 10;
  ai = { score: Math.min(95, s), intent: s >= 70 ? 'high' : s >= 40 ? 'medium' : 'low', summary: 'Rules-based score (LLM parse failed).', recommended_action: s >= 70 ? 'book_call_now' : s >= 40 ? 'nurture' : 'send_info', reply_email: { subject: 'Thanks for reaching out', body: 'Hi ' + (inputData.name || 'there').split(' ')[0] + ', thanks for your message — we are reviewing it now. To skip the back-and-forth, grab a time here: ' + inputData.booking_link }, reply_whatsapp: '', scored_by: 'rules_fallback' };
}
return { score: ai.score, intent: ai.intent, summary: ai.summary || '', recommended_action: ai.recommended_action || '', reply_subject: ai.reply_email.subject, reply_body: ai.reply_email.body, reply_whatsapp: ai.reply_whatsapp || '', scored_by: ai.scored_by || 'gpt-4o-mini' };
```

7. **Paths by Zapier (Smart Router):**
   - **HOT** (`score >= 70`): Webhooks POST to Z2's Catch Hook with all lead + AI fields. (Or continue inline: Gmail send → WhatsApp send → HubSpot create/update contact + deal → Slack message → Sheets `booking_followups` row.)
   - **WARM** (`40–69`): Gmail send Day 0 reply → HubSpot create/update (stage `nurturing`) → Sheets `nurture_state` row (`step=0, next_due=+2d, stopped=no`).
   - **COLD** (`< 40`): Gmail polite reply → HubSpot create/update (tag `cold`) → add to newsletter list (HubSpot list action, only with consent).
8. **Google Sheets → Create Row** (`execution_log`) with score, route, response time (Formatter: now − trigger time), `scored_by`.

## Z2 — Hot Lead Actions (if split from Z1)

Trigger: Catch Hook. Steps: OpenAI draft reply (strong model) → Gmail send → WhatsApp send (filter: phone present) → HubSpot create/update contact → HubSpot create deal → round-robin: **Storage by Zapier** counter key `rr_counter` (increment, modulo rep count, pick rep from a lookup table in a Code step) → Slack channel message with the hot-lead card → Sheets `booking_followups` row.

## Z3 — Nurture Sender (daily 09:30)

Trigger: Schedule by Zapier (daily). Steps: Google Sheets → Get Many Rows (`nurture_state`, filter `next_due <= today`, `stopped=no`) → Looping by Zapier over rows → HubSpot Find Contact → Filter: stage not booked/replied/unsubscribed → Gmail send the step's email (templates in `prompts/nurture-sequence.md`) → Sheets update row (`step+1`, next due +3d/+5d, or `stopped=yes` after Day 10).

## Z4 — Booking Listener

Trigger: Calendly → Invitee Created (native) and Invitee Canceled; or Catch Hook for Cal.com. Steps: HubSpot Find Contact → Update Contact (`hs_lead_status=meeting_booked`) → Sheets update `nurture_state` (`stopped=yes`) and `booking_followups` (`booked=yes`) → Slack alert. Separate path for cancellations/no-shows: Gmail reschedule email + CRM stage update. The 24h/72h reminders run inside Z3's daily schedule (add a `booking_followups` loop: due + not booked → reminder email → mark sent).

## Z5 — Daily Digest (09:00)

Trigger: Schedule by Zapier (daily 09:00, client timezone). Steps: Sheets Get Many Rows (`execution_log`, last 24h) → Code step aggregates counts + average response time → Slack message + Gmail digest to `digest_emails`.

## Limitations vs the n8n build (be upfront with clients)

- **No true multi-day waits** — nurture uses the daily-sender pattern (Z3), so sends happen at 09:30 daily, not at exact 48h marks. Acceptable for nurture; not for minute-level timing.
- **Paths are limited** (Zapier plan-dependent; multi-path needs a paid tier) and deeply nested routing gets hard to maintain. The 5-Zap split keeps each Zap readable.
- **Code steps are sandboxed** (no external npm packages, 30s limit) — the validation/fallback code above is written to fit.
- **Retries:** Zapier auto-retries failed steps with backoff on paid plans and holds errored Zaps for replay (Task History → Replay). There is no custom retry queue; use Task History replay + the `execution_log` idempotency check.
- **Cost:** Zapier charges per task; a hot lead runs ~15–20 tasks across Z1+Z2. At 1,000 leads/day this is the most expensive option — see `docs/pricing-playbook.md`. Zapier fits clients already standardized on Zapier at low-to-mid volume.
- **Config:** no single config file; values are pasted into prompts/steps. Keep a per-client config sheet and update every Zap when values change.
