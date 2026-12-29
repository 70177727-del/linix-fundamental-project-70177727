#!/usr/bin/env bash
# Check the website health endpoint and append a timestamped result to a log.
set -u
URL="${1:-http://127.0.0.1/health.txt}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT/logs"
LOG_FILE="$LOG_DIR/healthcheck.log"
if ! command -v curl >/dev/null 2>&1; then echo "Error: curl is required" >&2; exit 2; fi
mkdir -p "$LOG_DIR" || { echo "Error: cannot create log directory" >&2; exit 3; }
CODE="$(curl -sS -o /tmp/portfolio-health-body.$$ -w '%{http_code}' --max-time 10 "$URL" 2>/dev/null)" || CODE="000"
BODY="$(cat /tmp/portfolio-health-body.$$ 2>/dev/null || true)"; rm -f /tmp/portfolio-health-body.$$
STAMP="$(date '+%Y-%m-%d %H:%M:%S')"
if [[ "$CODE" == "200" && "$BODY" == *OK* ]]; then echo "$STAMP OK HTTP $CODE $URL" >> "$LOG_FILE"; echo "Health check passed (HTTP $CODE)"; exit 0; fi
echo "$STAMP FAIL HTTP $CODE $URL" >> "$LOG_FILE"
echo "Error: health check failed (HTTP $CODE; expected 200 and OK)" >&2
exit 1
