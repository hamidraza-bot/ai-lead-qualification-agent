# Prompt Pack: Nurture Sequence (WARM leads, Day 0 / 2 / 5 / 10)

**Used by:** `Compose Nurture Email` nodes in the main workflow.
**Stop rule (non-negotiable):** before every send, the workflow checks the CRM. If the lead replied, booked, or unsubscribed, the sequence stops immediately. Consent: only run nurture when `consent_marketing` is true or the client has a documented legitimate-interest basis.

**Placeholders:** `{{first_name}}`, `{{company}}`, `{{pain_point}}`, `{{offer}}`, `{{booking_link}}`, `{{company_name}}`, `{{from_name}}`

---

## Day 0 — sent immediately (this is the AI scoring reply)

Use `reply_email` from the scoring output. It thanks them, reflects their pain point back, and offers the booking link with a reply-by-email alternative. See `prompts/reply-email.md`.

## Day 2 — value first, soft invitation

**Subject:** A quick idea for {{company}}

> Hi {{first_name}},
>
> Thanks again for reaching out. Most teams we speak with are dealing with {{pain_point}}, and the fix usually starts with responding to every enquiry within a minute — before a competitor does.
>
> If it helps, here is a short look at how {{company_name}} handles it: {{booking_link}}
>
> No pressure either way.
>
> Best,
> {{from_name}}

## Day 5 — proof and mechanism

**Subject:** What happens in the first 60 seconds

> Hi {{first_name}},
>
> Quick follow-up: leads answered within 60 seconds convert up to 7x better than leads answered after an hour. Our {{offer}} shows exactly where your current follow-up leaks — no pitch, just the map.
>
> Grab a time here if useful: {{booking_link}}
>
> Best,
> {{from_name}}

## Day 10 — respectful close-the-loop

**Subject:** Should I close the loop?

> Hi {{first_name}},
>
> I do not want to keep emailing if the timing is wrong. If {{pain_point}} is still on your list, a 15-minute call will map the fastest win: {{booking_link}}
>
> If not, just reply "later" and I will check back next quarter.
>
> Best,
> {{from_name}}

## Generation prompt (if you prefer LLM-written nurture per lead)

```
Write nurture email {{step_number}} of 4 for {{company_name}} (offer: {{offer}}).
Lead: {{first_name}} at {{company}}. Known pain point: {{pain_point}}. Language: {{language}}. Tone: {{tone}}.
Email {{step_number}} purpose: [0=welcome+invite, 2=value+soft invite, 5=proof+mechanism, 10=close the loop].
Max 90 words. One link: {{booking_link}}. Never invent results, prices or client names. Return JSON: {"subject":"...","body":"..."}
```

## After Day 10

No reply → CRM stage `cold`, tag `nurture_completed`, monthly newsletter only (with consent). A reply at any point re-enters the main workflow as a new `email`/`whatsapp` lead and is re-scored with the conversation context.
