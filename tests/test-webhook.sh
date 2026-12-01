#!/usr/bin/env bash
# Fire the 20 sample leads at the n8n website-form webhook.
# Usage:  N8N_WEBHOOK_URL="https://your-n8n.example.com/webhook/lead" ./tests/test-webhook.sh
# Tip: use your own test inbox addresses in sample-data/sample-leads.json before running,
# so AI replies land in an inbox you control. The shipped file uses example addresses.
set -euo pipefail

WEBHOOK_URL="${N8N_WEBHOOK_URL:-}"
if [[ -z "$WEBHOOK_URL" ]]; then
  echo "Set N8N_WEBHOOK_URL first, e.g.:"
  echo '  N8N_WEBHOOK_URL="https://your-n8n.example.com/webhook/lead" ./tests/test-webhook.sh'
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LEADS_FILE="$SCRIPT_DIR/../sample-data/sample-leads.json"
DELAY="${TEST_DELAY_SECONDS:-3}"

command -v python3 >/dev/null || { echo "python3 is required"; exit 1; }
command -v curl >/dev/null || { echo "curl is required"; exit 1; }

echo "Sending sample leads to: $WEBHOOK_URL"
echo "Delay between leads: ${DELAY}s"
echo

python3 - "$LEADS_FILE" <<'PY' | while IFS= read -r line; do
import json, sys
leads = json.load(open(sys.argv[1]))
for lead in leads:
    print(json.dumps({"id": lead["id"], "expected": lead["expected_route"], "payload": lead["payload"]}))
PY
  id="$(printf '%s' "$line" | python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])')"
  expected="$(printf '%s' "$line" | python3 -c 'import json,sys; print(json.load(sys.stdin)["expected"])')"
  payload="$(printf '%s' "$line" | python3 -c 'import json,sys; print(json.dumps(json.load(sys.stdin)["payload"]))')"
  code="$(curl -s -o /tmp/lead-agent-response.txt -w '%{http_code}' -X POST "$WEBHOOK_URL" -H 'Content-Type: application/json' -d "$payload")"
  echo "Lead #${id} (expected ${expected}) -> HTTP ${code}"
  sleep "$DELAY"
done

echo
echo "Done. Now verify against tests/expected-outputs.md:"
echo "  1. execution_log rows (route, score, response_time_ms)"
echo "  2. CRM contacts/deals created or updated"
echo "  3. Reply emails / WhatsApp messages received"
echo "  4. Slack hot-lead alerts for HOT leads"
echo "  5. spam_log rows for leads #17, #18 (and #19 must NOT score 100)"
