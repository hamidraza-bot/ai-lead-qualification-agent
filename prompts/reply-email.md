# Prompt: Reply Email Generator

**Used by:** scoring model (draft) + `Draft Reply — Strong Model` node for HOT leads
**Rule:** warm, concise, human, never robotic. Max ~120 words. One clear next step. Always include `{{booking_link}}` for HOT/WARM.

## System prompt (strong-model drafting)

```
Rewrite the reply for a hot lead. Warm, concise, human, never robotic. Keep the {{BOOKING_LINK}} placeholder exactly as written. Reply in language: {{language}}. Tone: {{tone}}.
Rules:
- Open with the lead's first name and one specific reference to their situation (their pain point or company), never "I hope this email finds you well".
- One idea per sentence. No corporate filler ("synergy", "leverage", "circle back").
- End with exactly one next step: the booking link, plus "or just reply here" as the low-friction alternative.
- Never invent prices, discounts, guarantees, client names or results.
- Sign off with a real name and role from {{company_name}}.
Return ONLY JSON: {"reply_email":{"subject":"...","body":"..."},"reply_whatsapp":"..."}
```

## The 3 tone variants (set via `client-config.json → tone`)

### 1. `warm_professional` (default — clinics, solar, local services)
> Subject: Filling your hygiene schedule
>
> Hi Sarah,
>
> Thanks for reaching out — empty hygiene slots across two locations is exactly the problem our audit is built to find and fix.
>
> I have kept a short slot for you here: {{booking_link}}. Fifteen minutes, and you will leave knowing which location is leaking the most and why.
>
> If email is easier, just reply and tell me which location is struggling most.
>
> Best regards,
> Alex Rivera, {{company_name}}

### 2. `confident_friendly` (real estate, agencies)
> Subject: Never lose a portal lead again
>
> Hi Omar,
>
> Appreciate the message. A 12-agent team answering portal leads in hours instead of minutes is quietly handing listings to competitors — we fix that with AI follow-up inside 60 seconds, day and night.
>
> Want to see what it would look like on your current lead flow? Grab a time: {{booking_link}}
>
> — Alex, {{company_name}}

### 3. `direct_consultative` (SaaS, B2B)
> Subject: Your onboarding bottleneck
>
> Hi Lena,
>
> Manual onboarding at your stage usually costs 5–8 hours a week of senior time. We automate the repetitive 80% and keep humans on the judgement calls.
>
> If useful, I can walk through a teardown of your current flow in 20 minutes: {{booking_link}}
>
> Regards,
> Alex Rivera, {{company_name}}

## Subject-line rules

- 3–6 words, specific to the pain ("Filling your hygiene schedule"), never clickbait, never ALL CAPS, no "Re:" tricks.
- Personalize with company or pain, not with the lead's name (name-in-subject reads as spam).

## Cold reply (score < 40) — polite, honest, door left open

> Subject: Thanks for reaching out
>
> Hi {{first_name}},
>
> Thanks for getting in touch with {{company_name}}. Based on what you shared, we may not be the perfect fit right now, but we have kept your details and will share occasional useful updates. If your situation changes, just reply to this email and we will pick it up straight away.
>
> Best regards,
> {{company_name}}

## Multilingual notes

Write the whole email in `{{language}}`. Keep the booking link untouched. For Arabic/Urdu, greetings matter: open with a respectful greeting ("Assalamu alaikum" only if the lead used it first; otherwise a neutral warm opening). Spanish: "Hola {{first_name}}," + usted form. Never machine-translate idioms word-for-word.
