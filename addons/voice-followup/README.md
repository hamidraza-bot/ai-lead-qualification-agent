# Premium Add-on: AI Voice Follow-up Call

**What it does:** when a HOT lead has not booked within `voice_addon.delay_minutes` (default 30) of the AI reply, an AI voice agent phones them, answers basic questions from the client's FAQ, and either books them on the call or sends the booking link by WhatsApp/SMS. The call outcome is summarized, logged to the CRM, and posted to Slack.

**Files:** `voice-followup-workflow.json` (n8n, 19 nodes) · `vapi-assistant.json` (assistant config)

## How it works

1. The main workflow registers every hot lead in `booking_followups` with `voice_call_due_at = now + delay`.
2. This add-on polls every 5 minutes, skips booked/opted-out leads (CRM check), and places the call via **Vapi** (or Retell — swap instructions below).
3. Vapi's end-of-call webhook returns the transcript; the workflow summarizes the outcome (`booked / callback / not_interested / voicemail / no_answer`), logs it to `voice_calls`, alerts Slack, and WhatsApps the booking link when the outcome is booked/callback.

## Setup

1. Set `voice_addon.enabled: true` and `delay_minutes` in `client-config.json`; re-set `CLIENT_CONFIG_JSON`.
2. Create a Vapi account, import `vapi-assistant.json` (edit the system prompt with the client's offer, FAQs, and booking rules), buy/attach a phone number.
3. Env vars: `VAPI_API_KEY`, `VAPI_ASSISTANT_ID`, `VAPI_PHONE_NUMBER_ID`, `CLIENT_COMPANY_NAME`.
4. Import `voice-followup-workflow.json`, set the Vapi server URL to `…/webhook/voice-call-ended`, add a `voice_calls` tab to the Google Sheet, activate.
5. Test with your own phone number as a fake hot lead before any client use.

**Retell swap:** replace the `Vapi — Create Outbound Call` node URL with `https://api.retellai.com/v2/create-phone-call`, header `Authorization: Bearer {{ $env.RETELL_API_KEY }}`, body `{from_number, to_number, override_agent_id, retell_llm_dynamic_variables: {lead_name, company_name, booking_link, lead_id}}`. Point Retell's webhook at the same `voice-call-ended` path and adjust `Normalize Call Report` field names (`call.transcript`, `call.call_analysis.call_summary`).

## Compliance (read before enabling)

- Only call leads who enquired with the business and provided their number for contact. This is a follow-up to their enquiry, never cold calling.
- Respect local telemarketing/AI-call rules: several US states and the EU require AI disclosure and consent for automated calls. The assistant prompt opens with disclosure ("I'm an AI assistant calling from…"). Keep it.
- Calling window: 08:00–20:00 lead-local time. The poller checks CRM status; add the lead's timezone check before enabling for multi-timezone clients.
- Every call must offer an easy opt-out ("say 'stop' and we won't call again") and opt-outs set CRM `hs_lead_status=do_not_call`, which the poller respects.
- Recordings/transcripts are personal data: apply the same retention and deletion rules as the main system.

## Pricing guidance

Charge as a Pro/Enterprise add-on: setup $300–$600 + per-minute pass-through (Vapi/Retell + telephony ≈ $0.07–$0.15/min all-in at typical rates). A 2-minute call that books one extra meeting pays for a month of calls in most niches — see `docs/pricing-playbook.md`.
