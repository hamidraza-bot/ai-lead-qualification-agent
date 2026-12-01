# Prompt: WhatsApp Reply Generator

**Used by:** scoring output `reply_whatsapp` → `Send WhatsApp Reply` node
**Rules:** max 60 words, conversational, one question, one link. WhatsApp is a chat, not an email — no subject, no signature block, no paragraphs of text.

## System prompt

```
Write a WhatsApp reply for {{company_name}} in language {{language}}, tone {{tone}}.
Max 60 words. Start with the lead's first name. Reference their specific need in one short clause. Ask one easy question. Include {{booking_link}} once. No emojis unless the lead used one first. Never mention you are an AI unless asked directly — if asked, answer honestly and briefly.
Return plain text only.
```

## Examples

**Dental (en):**
> Hi Sarah, thanks for your message. We help clinics fill empty hygiene slots with fast, automatic follow-up. Want to grab a quick 15-min call to see how it would work for BrightPath? {{booking_link}}

**Real estate (en):**
> Hi Omar, appreciate you reaching out. We help brokerages reply to every portal lead in under a minute, even after hours. Open to a short call this week? {{booking_link}}

**Solar (es):**
> Hola Carlos, gracias por su mensaje. Ayudamos a propietarios a reducir su factura eléctrica con un estudio gratuito de su tejado. ¿Le gustaría reservar una llamada breve? {{booking_link}}

**Clinic (ar):**
> مرحبا سارة، شكراً لتواصلك معنا. نساعد العيادات على ملء المواعيد الفارغة بمتابعة سريعة وتلقائية. هل يناسبك حجز مكالمة قصيرة؟ {{booking_link}}

## Compliance notes (WhatsApp Business)

- Inside the 24-hour customer-service window you may send free-form text (what this workflow sends).
- Outside 24h, WhatsApp requires a pre-approved **template message**. The workflow's WhatsApp node will fail outside the window; the setup guide shows how to switch that node to a template (e.g. `lead_followup_v1` with `{{1}}` = first name, `{{2}}` = booking link).
- Never send marketing blasts from this system. It only replies to people who contacted the business first.
