# Premium Add-on: A/B Testing of Reply Variants

**What it does:** splits HOT/WARM replies between two (or more) reply variants — subject line, opening hook, CTA wording — and tracks which variant earns more replies and bookings. Winners get promoted into the main prompts; losers get retired with data, not opinions.

**Files:** `ab-test-config.json` (experiment definition) · `tracking-schema.md` (sheet/DB columns)

## How it works (n8n implementation)

1. Add a Code node **Assign Reply Variant** immediately after `Merge Reply Draft` (hot) and after `Setup Warm Nurture` (warm):

```javascript
// Deterministic 50/50 assignment by lead_id hash — same lead always gets the same variant,
// and assignment is reproducible/auditable from the log.
const data = $json;
const experiment = {
  id: 'reply-hook-v1',
  variants: [
    { key: 'A', subject_style: 'pain_specific', cta: 'Grab a time here' },
    { key: 'B', subject_style: 'curiosity', cta: 'See how it would work for you' }
  ]
};
const h = parseInt(data.lead.lead_id.replace('ld_', ''), 16);
const variant = experiment.variants[h % experiment.variants.length];
data.ab_test = { experiment_id: experiment.id, variant: variant.key, assigned_at: new Date().toISOString() };
if (variant.key === 'B' && data.ai && data.ai.reply_email) {
  // Variant B: curiosity subject + softer CTA (booking link untouched)
  data.ai.reply_email.subject = 'A quick idea for ' + (data.lead.company || 'your team');
  data.ai.reply_email.body = data.ai.reply_email.body.replace('grab a time', 'see how it would work for you');
}
return [{ json: data }];
```

2. Log `experiment_id` + `variant` on every `execution_log` row (add the two columns; extend `Build Audit Log Row` to include them).
3. Outcomes are joined later: replies re-enter as new lead events (match by email), bookings arrive via workflow 02 (match by email). The tracking sheet computes per-variant reply rate and booking rate.
4. **Decision rule:** run until each variant has ≥100 sends or 3 weeks pass, whichever is later. Promote a variant only if its booking rate is ≥20% relatively higher (e.g. 30% vs 25%) — smaller gaps are noise at SMB volumes. Record the decision in the tracking sheet and update `prompts/reply-email.md` + the drafting prompt.

## What to test (in priority order)

1. **Subject line** — pain-specific vs curiosity vs plain ("Your enquiry"). Biggest lever on open/reply.
2. **First sentence** — pain mirror vs social-proof-free direct offer.
3. **CTA wording** — "Grab a time" vs "See how it would work" vs two-time-options ("Tue 10:00 or Thu 14:00?").
4. **WhatsApp length** — 40 words vs 60 words; question-first vs link-first.
5. **Nurture Day 2 angle** — value tip vs proof/mechanism.

Change **one** element per experiment. Testing subject + CTA together tells you nothing about which worked.

## Guardrails

- Never A/B test anything deceptive (fake "Re:", fake scarcity, invented results). Variants must all be honest.
- Keep the control (current best) in every experiment so you can always roll back.
- Segment results by route (HOT vs WARM) and language — a variant that wins in English may lose in Spanish.
- Stop an experiment early only for harm (complaints, unsubscribes spike), never for early "winning" — early noise is the classic A/B trap.

## Pricing guidance

Bundle into Enterprise, or $200–$400 setup + monthly experiment report. The report (variant table + decision + next test) is the deliverable clients actually pay for.
