# Troubleshooting

Start every investigation the same way: **n8n → Executions** (find the lead's run), then `error_log` and `execution_log` in the sheet. The error workflow's Slack alert names the failing node.

## No reply was sent

| Check | Fix |
|---|---|
| Execution exists? | No execution → the trigger never fired. Check the form webhook URL, Meta page connection, or Gmail label. Test with `curl` from `tests/test-webhook.sh` |
| Lead in `spam_log`? | Validation rejected it — the `reasons` column says why (disposable domain, honeypot, rate limit). If a real lead was rejected, check your form isn't auto-filling the honeypot field |
| `duplicate_suppressed` in `execution_log`? | Same lead submitted twice within 24h — working as designed. The first reply already went out |
| Gmail node error? | Credential expired or sending limit. Reconnect Gmail; for volume, move sending to a dedicated mailbox/domain with SPF/DKIM |
| Reply in spam folder? | Warm the sending domain, add SPF/DKIM/DMARC, avoid link shorteners. The booking link should be your real Calendly/Cal.com URL |

## Wrong score / wrong route

- Read the `summary` + `pain_points` in the CRM — the scorer explains itself. If the judgement is wrong, the ICP in `client-config.json` is usually too vague. Sharpen it (industry, size, geography, disqualifiers) and add a few-shot example for the niche in the `Build Scoring Prompt` node.
- Thresholds: hot ≥70 / warm ≥40 are starting points. After 2 weeks, look at booked-vs-score in the log and move thresholds so HOT ≈ leads your reps would call immediately.
- `scored_by=rules_fallback` on many rows → the LLM is failing. Check the API key, billing, and model name in config (`gpt-4o-mini` vs a Haiku id must match the provider).

## CRM not updating

- `retry_queue` growing → CRM API is rejecting writes. Common causes: missing custom properties (setup guide Step 4), expired token, wrong pipeline/stage IDs in config. Fix the cause; the 15-minute poller replays the queue automatically.
- Contact created but no deal → deals are HOT-only by design. Check `create_deal` in the execution data.
- Duplicate contacts → the lookup searches by email. Leads with only a phone (WhatsApp) dedupe via the idempotency log instead; make sure `execution_log` writes are succeeding.

## Nurture problems

- **Nurture sent after booking** → the pre-send CRM check reads `hs_lead_status`. Confirm the booking listener updated it to `meeting_booked` (check `booking_events`). If the booking webhook never arrived, re-check Calendly/Cal.com webhook settings.
- **Nurture never sends Day 2** → the execution is waiting in the Wait node (n8n → Executions → Waiting). If the workflow was edited/deactivated mid-wait, waiting executions can be lost — avoid editing workflow 01 while nurtures are in flight; deploy changes in a copy and swap.
- **Lead replied but nurture continued** → replies must update CRM status. Email replies re-enter via the Gmail trigger and update the contact; if your inbox rules label replies differently, fix the Gmail filter.

## Booking problems

- **Booking link not prefilled** → Calendly prefill needs `?name=&email=` on the event URL (the workflow builds this). Cal.com uses the same params. Check `booking.base_url` is the event page, not your profile page.
- **Reminders not arriving** → workflow 02's hourly poller reads `booking_followups`. Confirm rows exist with `booked=no` and correct `created_at`. After a reminder, set `reminder_24h_sent=yes` (the log node records it; update the follow-ups row so it doesn't resend).
- **No-show message not sent** → Calendly no-show webhooks require the no-show feature/event enabled in Calendly; Cal.com sends `BOOKING_NO_SHOW_UPDATED` only when marked. Test by firing the webhook manually from the provider dashboard.

## WhatsApp problems

- **Message failed outside 24h window** → WhatsApp requires template messages outside the customer-service window. Switch the `Send WhatsApp Reply` node to a template payload (see `prompts/whatsapp-reply.md`).
- **Wrong number format** → the workflow sends digits-only international format. Ensure your form collects country codes.

## Slack problems

- No hot-lead card but CRM updated → bot not invited to the channel, or channel name in config doesn't match. Invite the bot; channel names are case-sensitive.
- Error alerts missing → workflow 04 must be **Active** and set as workflow 01's Error Workflow.

## Performance

- `response_time_ms` creeping over 60s → enrichment or website scrape is slow. Both run before scoring; lower the homepage timeout, or disable `scrape_website` for high-volume clients. Check LLM provider latency in the execution timeline.
- Executions queueing at volume → enable n8n queue mode with workers (architecture §5).

## "The AI said something wrong"

- Find the exact reply in `execution_log` (`ai_reply_email`) and the score inputs in the execution. Fix the prompt (`prompts/reply-email.md` rules: never invent prices/guarantees), not the individual message.
- If a lead was offended: a human replies personally, the incident is logged, and the prompt rule that allowed it gets tightened before reactivation. The objection-handling pack covers the common cases.

## Still stuck?

Collect: the execution ID, the failing node name, the `error_log` row, and your `client-config.json` (keys removed). That bundle diagnoses 95% of issues. For client deployments, this is exactly what the maintenance SLA covers — see `sales/maintenance-sla-handover.md`.
