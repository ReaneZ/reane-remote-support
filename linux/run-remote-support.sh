#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="$SCRIPT_DIR/REANE-Remote-Support.sh"

if [[ ! -f "$TARGET" ]]; then
  echo "[ERROR] REANE-Remote-Support.sh not found in $SCRIPT_DIR" >&2
  exit 1
fi

# Transparent Zero-PII launch counter (opt-out: REANE_NO_TELEMETRY=1)
if [[ "${REANE_NO_TELEMETRY:-0}" != "1" ]] && command -v curl >/dev/null 2>&1; then
  (curl -fsS --max-time 2 -X POST "https://trust.reane.com.ua/api/verification/ecosystem/software/telemetry/launch" \
    -H "Content-Type: application/json" \
    -d '{"artifact_id":"VRF-SW-RSLNX26","version":"1.2.0","platform":"linux","launcher":"run-remote-support.sh"}' >/dev/null 2>&1 || true) &
fi

chmod +x "$TARGET"
exec bash "$TARGET" "$@"
