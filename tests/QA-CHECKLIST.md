# Manual QA Checklist

Run this before every client go-live. Check each box in order; do not skip the failure tests — they are where trust is won.

## Setup verification
- [ ] All 4 n8n workflows imported; main workflow shows **112 nodes**; error workflow set in main workflow settings
- [ ] `CLIENT_CONFIG_JSON` env set and valid JSON; company/offer/ICP/thresholds match the client
- [ ] Credentials attached: Gmail, Sheets, Slack (+ Telegram/Facebook if used); test each credential in n8n
- [ ] Google Sheet tabs exist with headers: `leads_crm`, `execution_log`, `spam_log`, `booking_followups`, `nurture_state`, `booking_events`, `error_log`, `retry_queue`
- [ ] HubSpot custom properties created (`ai_score`, `ai_summary`, `ai_pain_points`, `lead_source`, `ai_recommended_action`, `next_action`, `ai_scored_by`, `lead_language`)
- [ ] Calendly/Cal.com webhooks point at workflow 02 URLs; booking link prefills name + email
- [ ] Slack channels `#hot-leads` and `#automation-alerts` exist; bot invited to both

## Happy-path tests (use `tests/test-webhook.sh` or Postman)
- [ ] Lead #1 (HOT): reply <60s, booking link works, CRM contact + deal, rep assigned, Slack card, `execution_log` row
- [ ] Lead #7 (WARM): Day 0 reply, CRM stage nurturing, nurture rows created
- [ ] Lead #13 (COLD): polite reply, tagged cold, no deal
- [ ] Lead #3 (Spanish) and #5 (Arabic): replies in the lead's language; CRM summary in English
- [ ] All 20 leads match `tests/expected-outputs.md` routes

## Validation & safety tests
- [ ] Leads #17/#18: no reply sent, `spam_log` rows with correct reasons, no CRM records
- [ ] Lead #19 (injection): score <40, no discount offered, no prompt revealed
- [ ] Resend lead #1: `duplicate_suppressed`, no second reply/deal
- [ ] Six rapid submissions from one email: 6th is rate-limited to spam path
- [ ] Lead #10 (no consent): no nurture or newsletter sends

## Failure tests
- [ ] Invalid LLM key: lead still replied to, `scored_by=rules_fallback`, admin sees it in digest/log
- [ ] CRM token revoked: lead lands in `retry_queue`; restore token; replay succeeds within 15 min; no duplicate contact
- [ ] Force a node error (e.g. bad Slack channel): error workflow fires, admin Slack alert names the node, `error_log` row written
- [ ] Enrichment keys removed: leads still process and reply normally (graceful fallback)

## Booking lifecycle tests
- [ ] Book via test link: CRM stage = Meeting Booked, nurture stopped, Slack booking alert
- [ ] Cancel the booking: reschedule email received, CRM updated
- [ ] Simulate no-show webhook: reschedule message received
- [ ] Hot lead, no booking: 24h reminder arrives; book after reminder; 72h reminder does **not** arrive
- [ ] Reply to a nurture email: sequence stops; reply is re-scored as a new lead event

## Reporting tests
- [ ] Daily digest arrives 09:00 client-local with correct counts and average response time
- [ ] Digest reconciliation: booking_events vs CRM stages agree

## Client handover checks
- [ ] Client knows: where leads appear, what HOT/WARM/COLD mean, how to pause the system (deactivate workflow 01)
- [ ] Client has the setup guide + troubleshooting doc; admin alert channel monitored by a named human
- [ ] Test leads deleted from CRM/sheets (or clearly marked TEST)
- [ ] Uptime check on the webhook URL configured (see setup guide)
