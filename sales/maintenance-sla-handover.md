# Maintenance, SLA Terms & Handover Checklist

## Maintenance (included in every retainer)

- **Monitoring:** error workflow alerts + uptime check reviewed each business day; failed leads replayed from the retry queue.
- **Monthly tuning:** review score-vs-booking data, adjust thresholds/ICP/prompt wording; one change at a time, logged.
- **Prompt care:** reply templates reviewed monthly for tone drift and new objections; objection pack updated from real replies.
- **Platform updates:** n8n/workflow updates tested on a copy before production swap; never edited live mid-nurture.
- **Monthly report (Pro+):** leads, routes, bookings, response times, fallback rate, one recommended improvement.

## SLA

| Item | Starter | Pro | Enterprise |
|---|---|---|---|
| Response to critical failure (leads not flowing) | Next business day | Same business day | Within 4 business hours |
| Response to non-critical issue | 2 business days | Next business day | Same business day |
| Fix target (critical) | 2 business days | 1 business day | Same business day |
| Uptime target (automation layer) | 99% monthly | 99.5% monthly | 99.5% monthly + priority queue |
| Tuning cadence | Quarterly | Monthly | Monthly + quarterly strategy call |

**Critical** = leads not being captured/replied to, or wrong messages being sent. **Non-critical** = reporting, cosmetic, or single-channel degradation with fallback active. Third-party outages (LLM/CRM/calendar providers) are covered by fallbacks + retries; SLA clocks pause while a provider is down, and the client is informed via the admin channel.

**Client responsibilities:** keep CRM/calendar/Slack access active; tell us about offer/price/team changes; review the monthly report; a named human watches the hot-leads channel during business hours.

## Handover checklist (go-live day)

- [ ] QA checklist (`tests/QA-CHECKLIST.md`) fully passed, including failure tests
- [ ] Test leads removed or marked TEST in CRM + sheets
- [ ] Client team trained (30-min call): where leads appear, HOT/WARM/COLD meaning, how to take over a conversation, how to pause the system
- [ ] Admin alert channel has a named client-side watcher
- [ ] Client receives: setup guide, troubleshooting doc, config summary (their `client-config.json` values), credential inventory (what exists where — no secret values in documents)
- [ ] Success metric + 30-day review date agreed and calendared
- [ ] Billing: setup invoiced; retainer start date = go-live date

## Offboarding (if the client leaves)

- Export: CRM data is already theirs; provide `execution_log` export and the filled `client-config.json`.
- Workflows: hand over the JSON files + this repo (MIT licensed) so their next engineer can run it.
- Access: revoke our invites/tokens together on a call; rotate any shared keys.
- Data: delete client lead data from our sheets/logs within 30 days of termination, confirmed in writing.
