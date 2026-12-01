#!/usr/bin/env bash
# Import the 4 AI Lead Agent workflows into n8n via its REST API.
#
# Prerequisites:
#   1. n8n is running and you have created the owner account in the UI.
#   2. Create an API key: n8n Settings -> n8n API -> Create an API key.
#
# Usage:
#   N8N_BASE_URL="https://your-n8n.example.com" N8N_API_KEY="..." ./deploy/import-workflows.sh
#
# What it does:
#   - Imports 04-error-handler first and activates it.
#   - Imports 01, 02, 03 (left INACTIVE until you attach credentials).
#   - Prints the workflow IDs and the exact next steps.
# Credentials (Gmail/Sheets/Slack) cannot be created via API with secrets from
# this repo — attach them in the n8n UI after import (5 minutes).
set -euo pipefail

BASE="${N8N_BASE_URL:-}"
KEY="${N8N_API_KEY:-}"
if [[ -z "$BASE" || -z "$KEY" ]]; then
  echo "Set N8N_BASE_URL and N8N_API_KEY first (n8n Settings -> n8n API)."
  exit 1
fi
BASE="${BASE%/}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WF_DIR="$SCRIPT_DIR/../workflows/n8n"
command -v curl >/dev/null || { echo "curl is required"; exit 1; }
command -v python3 >/dev/null || { echo "python3 is required"; exit 1; }

import_one() {
  local file="$1"
  local payload
  # n8n API accepts {name, nodes, connections, settings}; strip export-only fields.
  payload="$(python3 - "$file" <<'PY'
import json, sys
wf = json.load(open(sys.argv[1]))
out = {"name": wf["name"], "nodes": wf["nodes"], "connections": wf["connections"], "settings": wf.get("settings", {})}
print(json.dumps(out))
PY
)"
  local resp
  resp="$(curl -s -X POST "$BASE/api/v1/workflows" -H "X-N8N-API-KEY: $KEY" -H "Content-Type: application/json" -d "$payload")"
  printf '%s' "$resp" | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("id") or ("ERROR: "+json.dumps(d)[:300]))'
}

activate() {
  local id="$1"
  curl -s -X POST "$BASE/api/v1/workflows/$id/activate" -H "X-N8N-API-KEY: $KEY" >/dev/null
}

echo "Importing into $BASE ..."
ERR_ID="$(import_one "$WF_DIR/04-error-handler.json")"; echo "04-error-handler        -> $ERR_ID"
MAIN_ID="$(import_one "$WF_DIR/01-main-lead-agent.json")"; echo "01-main-lead-agent      -> $MAIN_ID"
BOOK_ID="$(import_one "$WF_DIR/02-booking-listener.json")"; echo "02-booking-listener     -> $BOOK_ID"
DIGEST_ID="$(import_one "$WF_DIR/03-daily-digest.json")"; echo "03-daily-digest         -> $DIGEST_ID"

if [[ "$ERR_ID" != ERROR* ]]; then
  activate "$ERR_ID"
  echo "Error handler activated."
fi

cat <<EOF

Next steps in the n8n UI:
  1. Open workflow 01 -> Settings -> Error Workflow -> select "AI Lead Agent — Error Handler".
  2. Attach credentials: Gmail, Google Sheets, Slack (nodes missing credentials are highlighted).
  3. Set workflow 03 timezone to the client's timezone.
  4. Activate 01, 02, 03.
  5. Test:  N8N_WEBHOOK_URL="$BASE/webhook/lead" ./tests/test-webhook.sh
EOF
