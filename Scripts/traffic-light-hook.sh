#!/bin/bash
{
  STATE="$1"
  STATUS_DIR="$HOME/.claude/traffic-light"
  mkdir -p "$STATUS_DIR"

  PAYLOAD="$(cat -)"
  SESSION_ID=$(printf '%s' "$PAYLOAD" | grep -o '"session_id"[^,}]*' | head -1 | sed -E 's/.*:[[:space:]]*"([^"]*)".*/\1/')
  EVENT=$(printf '%s' "$PAYLOAD" | grep -o '"hook_event_name"[^,}]*' | head -1 | sed -E 's/.*:[[:space:]]*"([^"]*)".*/\1/')
  [ -z "$SESSION_ID" ] && SESSION_ID="unknown"
  [ -z "$EVENT" ] && EVENT="unknown"
  TS=$(date +%s)

  cat > "$STATUS_DIR/status.json.tmp" <<EOF
{"state":"$STATE","event":"$EVENT","session_id":"$SESSION_ID","ts":$TS}
EOF
  mv -f "$STATUS_DIR/status.json.tmp" "$STATUS_DIR/status.json"
} 2>/dev/null
exit 0
