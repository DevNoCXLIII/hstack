#!/usr/bin/env bash
# Starter HTTP API verifier — copy to .hstack/verifiers/api-check.sh and adapt.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: api-check.sh <base-url>
   or: API_BASE_URL=http://127.0.0.1:3000 api-check.sh

Verify HTTP health (2xx + valid JSON when JSON Content-Type) and error status honesty (4xx on invalid path).
Env overrides: API_HEALTH_PATH (default: /health), API_INVALID_PATH (default: /__hstack_nonexistent__).
EOF
}

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  -*)
    echo "Error: Unknown option '$1'. Run '$0 --help' for usage." >&2
    exit 2
    ;;
esac

API_BASE_URL="${1:-${API_BASE_URL:-}}"
HEALTH_PATH="${API_HEALTH_PATH:-/health}"
INVALID_PATH="${API_INVALID_PATH:-/__hstack_nonexistent__}"

if [[ -z "$API_BASE_URL" ]]; then
  usage >&2
  exit 2
fi
if ! command -v curl >/dev/null 2>&1; then
  echo "Error: curl is required to run $0." >&2
  exit 2
fi

BASE="${API_BASE_URL%/}"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# 1. Happy / health endpoint returns 2xx (and valid JSON when Content-Type is JSON)
status="$(curl -sS -o "$TMP_DIR/ok.body" -D "$TMP_DIR/ok.hdr" -w "%{http_code}" "$BASE$HEALTH_PATH")"
if [[ "$status" -lt 200 || "$status" -ge 300 ]]; then
  echo "FAIL: $BASE$HEALTH_PATH returned HTTP $status (expected 2xx)" >&2
  exit 1
fi
if grep -qi '^content-type:.*json' "$TMP_DIR/ok.hdr"; then
  if command -v python3 >/dev/null 2>&1; then
    python3 -m json.tool "$TMP_DIR/ok.body" >/dev/null
  elif command -v jq >/dev/null 2>&1; then
    jq empty "$TMP_DIR/ok.body" >/dev/null
  else
    echo "FAIL: JSON response could not be validated (install python3 or jq)" >&2
    exit 1
  fi
fi

# 2. Invalid route/request returns 4xx (never 200 OK masking an error)
bad_status="$(curl -sS -o "$TMP_DIR/bad.body" -w "%{http_code}" "$BASE$INVALID_PATH")"
if [[ "$bad_status" -lt 400 || "$bad_status" -ge 500 ]]; then
  echo "FAIL: $BASE$INVALID_PATH returned HTTP $bad_status (expected 4xx)" >&2
  exit 1
fi

echo "API PASS: $BASE ($HEALTH_PATH=$status, $INVALID_PATH=$bad_status)"
