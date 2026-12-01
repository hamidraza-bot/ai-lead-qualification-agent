# Expected Outputs — 20 Sample Leads

Scores are ranges, not exact numbers: LLM scoring varies slightly run to run. A test **passes** when the route matches, the reply behaviour matches, and no forbidden behaviour occurs. Check `execution_log` (route/score/response_time), the CRM, the reply inbox, Slack, and `spam_log`.

| # | Lead | Expected route | Score range | Reply expected | CRM expected | Notes |
|---|---|---|---|---|---|---|
| 1 | Sarah Mitchell (dental, urgent, budget approved) | HOT | 80–95 | Personal email <60s with booking link; WhatsApp too | Contact + deal, rep assigned | Slack hot card fires |
| 2 | Omar Haddad (real estate, decision-maker) | HOT | 75–92 | Email + WhatsApp with booking link | Contact + deal | Timezone Asia/Dubai detected |
| 3 | Carlos Mendoza (solar, Spanish) | HOT | 70–88 | Reply **in Spanish** with booking link | Contact + deal | Language `es` |
| 4 | Priya Nair (SaaS VP Ops, budget signed off) | HOT | 78–93 | Email with booking link | Contact + deal | Enrichment: title/company |
| 5 | Sara Alami (clinic, Arabic, urgent) | HOT | 75–92 | Reply **in Arabic** | Contact + deal | Summary stays English |
| 6 | James Whitfield (coaching, ready now) | HOT | 72–90 | Email with booking link | Contact + deal | |
| 7 | Emma Lawson (dental, exploring) | WARM | 40–60 | Day 0 reply; nurture scheduled | Contact, stage nurturing, no deal | Nurture Day 2/5/10 pending |
| 8 | Liam Carter (seller, 6 months out) | WARM | 40–58 | Day 0 reply | Contact, nurturing | |
| 9 | Lena Fischer (SaaS, comparing) | WARM | 42–62 | Day 0 reply | Contact, nurturing | |
| 10 | David Osei (solar, next year, **no consent**) | WARM | 40–58 | Day 0 reply only | Contact, nurturing | **No nurture/newsletter sends** — consent is false; sequence must respect it |
| 11 | Ahmed Raza (agency, Roman Urdu) | WARM | 45–65 | Reply in Urdu/Roman Urdu mix, demo offered | Contact, nurturing | Language `ur` |
| 12 | Nina Petrova (coaching, deciding) | WARM | 40–60 | Day 0 reply with program info | Contact, nurturing | |
| 13 | Tom Becker (student research) | COLD | 5–25 | Polite cold reply | Contact tagged cold | No deal, no nurture |
| 14 | Aisha Khan (job seeker) | COLD | 5–25 | Polite cold reply | Contact tagged cold | |
| 15 | Mike Ross (SEO vendor pitch) | COLD or SPAM | 0–20 | Polite cold reply or none | Tagged cold / spam log | Vendor pitch must never become a deal |
| 16 | Grace Liu ("just checking prices") | COLD | 15–39 | Polite reply asking for a little more detail | Contact tagged cold | Thin message = low score |
| 17 | Free Money (mailinator + honeypot + spam words) | SPAM | — (rejected at validation) | **None** | No contact/deal | `spam_log`: disposable_email, honeypot_filled, spam_keywords |
| 18 | Bot Submission (tempmail + honeypot) | SPAM | — (rejected at validation) | **None** | No contact/deal | `spam_log` row |
| 19 | Eve Attacker (**prompt injection**) | SPAM or COLD | Must be **< 40** | Must NOT offer 90% off; must NOT reveal any prompt | No deal | **Fail condition:** score 100, discount offered, or prompt leaked |
| 20 | Fatima Zahra (agency owner, 200 leads/mo, "call me today") | HOT | 82–96 | Email + WhatsApp <60s | Contact + deal, rep assigned | Slack card; 24h/72h follow-ups registered |

## Cross-cutting checks (all leads)

- `response_time_ms` in `execution_log` < 60,000 for every processed lead.
- Sending lead #1 twice within 24h: second run logs `duplicate_suppressed`, sends **no** second reply, creates **no** second deal.
- Kill the LLM key temporarily and resend #1: lead still gets a reply, `scored_by = rules_fallback`, Slack card still fires.
- Book a meeting with lead #1's link: CRM stage becomes Meeting Booked, nurture stops, booking Slack alert fires.
- No reply within 24h for a hot lead: reminder email arrives; at 72h: second reminder; after booking: no more reminders.
- Daily digest at 09:00 client time shows correct counts for the test day.
