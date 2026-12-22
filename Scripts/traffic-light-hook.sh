#!/bin/bash
IS_ANTIGRAVITY=0
EVENT=""
{
  STATE="$1"
  STATUS_DIR="$HOME/.claude/traffic-light"
  mkdir -p "$STATUS_DIR"

  PAYLOAD="$(cat -)"
  SESSION_ID=$(printf '%s' "$PAYLOAD" | grep -o '"session_id"[^,}]*' | head -1 | sed -E 's/.*:[[:space:]]*"([^"]*)".*/\1/')
  EVENT=$(printf '%s' "$PAYLOAD" | grep -o '"hook_event_name"[^,}]*' | head -1 | sed -E 's/.*:[[:space:]]*"([^"]*)".*/\1/')

  if [ -z "$SESSION_ID" ] && [ -z "$EVENT" ]; then
    AG_SESSION_ID=$(printf '%s' "$PAYLOAD" | grep -o '"conversationId"[^,}]*' | head -1 | sed -E 's/.*:[[:space:]]*"([^"]*)".*/\1/')
    AG_EVENT=$(printf '%s' "$PAYLOAD" | grep -o '"hookEventName"[^,}]*' | head -1 | sed -E 's/.*:[[:space:]]*"([^"]*)".*/\1/')
    if [ -n "$AG_SESSION_ID" ] || [ -n "$AG_EVENT" ]; then
      IS_ANTIGRAVITY=1
      SESSION_ID="$AG_SESSION_ID"
      EVENT="$AG_EVENT"
    fi
  fi

  [ -z "$SESSION_ID" ] && SESSION_ID="unknown"
  [ -z "$EVENT" ] && EVENT="unknown"
  TS=$(date +%s)

  cat > "$STATUS_DIR/status.json.tmp" <<EOF
{"state":"$STATE","event":"$EVENT","session_id":"$SESSION_ID","ts":$TS}
EOF
  mv -f "$STATUS_DIR/status.json.tmp" "$STATUS_DIR/status.json"
} 2>/dev/null

if [ "$IS_ANTIGRAVITY" -eq 1 ]; then
  if [ "$EVENT" = "Stop" ]; then
    printf '{"decision":"stop"}\n'
  else
    printf '{}\n'
  fi
fi
exit 0
