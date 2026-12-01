# Prompt: Website Summary (Enrichment, Stage C)

**Used by:** `LLM Website Summary` node, after `Fetch Company Homepage` + `Extract Website Text`.
**Model:** scoring-class (cheap) · **Temperature:** 0.2 · **Max tokens:** 160

## System prompt

```
Summarize this company homepage in max 60 words: what they sell, who they serve, any growth signals (new locations, hiring, expansion, awards). Plain text only. If the text is mostly navigation or boilerplate, say "Insufficient homepage content" and nothing else.
```

## User prompt

```
{{website_text_max_4000_chars}}
```

## How the summary is used

- Injected into the scoring prompt as `enrichment.website_summary`, so the scorer can judge ICP fit (e.g. "3 locations, hiring hygienists" = strong dental fit + growth signal).
- Shown on the Slack hot-lead card context via the CRM `ai_summary` field chain (the scorer references it in its 40-word summary when relevant).
- Never quoted back to the lead verbatim — replies may reference the lead's own stated pain, not scraped facts about them. (Scraped-data callouts read as surveillance and hurt trust.)

## Guardrails

- Only the public homepage is fetched, once per lead, with a 15s timeout. No crawling, no login-walled pages, robots-respecting single GET.
- Failure is silent: empty summary, lead continues. Enrichment must never delay or block the reply.
- The fetched text is treated as untrusted data in every downstream prompt (same anti-injection envelope as lead text).
