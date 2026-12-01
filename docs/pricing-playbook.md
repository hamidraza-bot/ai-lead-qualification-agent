# Pricing Playbook — What to Charge & What It Costs You

For the seller (you), not the client. Client-facing tiers are in `sales/proposal-template.md`.

## Your delivery cost per client (monthly, at 1,000 leads/month)

| Item | Cost | Notes |
|---|---|---|
| LLM scoring + drafting | $2 – $5 | Mini/Haiku scoring + strong-model drafting on hot leads only |
| Enrichment (Apollo) | $0 – $49 | Optional; free tier covers low volume. Pass through or disable |
| n8n hosting (shared VPS, queue mode) | $2 – $5 per client | One $10–20 VPS serves several clients; dedicated instance for Enterprise |
| Sheets/Slack/Gmail | $0 | Free tiers suffice |
| Voice add-on (if enabled) | $0.07–$0.15/min | Pass through at cost + margin |
| **Total marginal cost** | **~$5 – $60/mo** | Your margin is in setup + retainer, not infra |

## Recommended pricing (international SMB/agency market)

| Tier | Setup | Monthly | Positioning |
|---|---|---|---|
| **Starter** | $490 | $149/mo | One channel (website form), Sheets or HubSpot, email replies, Slack alerts, digest |
| **Pro** | $990 | $299/mo | All channels incl. WhatsApp + Meta, nurture, booking lifecycle, dashboard, monthly tuning |
| **Enterprise** | $1,990 | $599/mo | Everything + voice add-on, A/B testing, multi-location/rep routing, priority SLA |

Add-ons: voice follow-up setup $300–$600 + per-minute pass-through; dashboard $250–$500; extra niche/location config $200 each.

**Anchoring:** price against the cost of one lost client, not against software. A dental clinic's new patient is worth $500–$2,000; one recovered lead a month pays for Pro. A real-estate commission pays for a year. Use the ROI calculator (`sales/roi-calculator.md`) live on the sales call.

## Discount & negotiation rules

- Never discount setup below 20% without removing scope (drop a channel or the dashboard, not the price).
- Annual prepay: 2 months free on the retainer. Setup stays full price.
- First-client / case-study discount: 30% setup in exchange for a testimonial + logo + results permission. Time-box it ("first 3 clients").
- Free pilot: 14 days on one channel with a success metric agreed in writing (e.g. "every lead answered <60s, ≥X bookings"). Pilot converts to Starter setup credited 50%.

## Marketplace positioning (Fiverr / Upwork)

- Gig title angle: "AI lead qualification & booking agent — reply to every lead in 60 seconds (n8n AI automation)".
- Packages mirror the tiers: Basic = Starter scope, Standard = Pro, Premium = Enterprise. Keep package promises identical to the proposal template so marketplace and direct pricing never contradict.
- Buyer requirements: ask only for what delivery needs (website/form access via invite, CRM invite, booking link, logo/brand tone). **Never ask for passwords or API keys in chat** — clients add keys in their own n8n/hosting or via secure invite.
- Demo asset: the 90-second video (`sales/demo-video-script.md`) + a live test form that triggers a real Slack card during the call.

## When a client is not a fit

- Fewer than ~20 leads/month: the ROI math fails; offer the Sheets-only Starter or a one-time setup without retainer.
- No CRM and no willingness to use Sheets: decline — without a system of record, dedupe/audit guarantees collapse.
- Wants cold outreach/spam blasting: decline. This system replies to inbound enquiries only; that boundary protects deliverability and your reputation.
