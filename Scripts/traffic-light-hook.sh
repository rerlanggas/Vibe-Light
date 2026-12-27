#!/bin/bash
IS_ANTIGRAVITY=0
EVENT=""
{
  STATE="$1"
  STATUS_DIR="$HOME/.claude/traffic-light"
  SESSIONS_DIR="$STATUS_DIR/sessions"
  STALE_SECONDS=900
  mkdir -p "$SESSIONS_DIR"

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

  # In Antigravity, Stop fires when a turn ends even if background tasks are still running (fullyIdle: false or omitted in protojson).
  if [ "$IS_ANTIGRAVITY" -eq 1 ] && [ "$EVENT" = "Stop" ] && [ "$STATE" = "green" ]; then
    if printf '%s' "$PAYLOAD" | grep -q '"fullyIdle"[[:space:]]*:[[:space:]]*false'; then
      STATE="red"
    elif ! printf '%s' "$PAYLOAD" | grep -q '"fullyIdle"[[:space:]]*:[[:space:]]*true' \
      && printf '%s' "$PAYLOAD" | grep -q '"terminationReason"[[:space:]]*:[[:space:]]*"NO_TOOL_CALL"'; then
      STATE="red"
    fi
  fi

  [ -z "$SESSION_ID" ] && SESSION_ID="unknown"
  [ -z "$EVENT" ] && EVENT="unknown"
  SAFE_SID=$(printf '%s' "$SESSION_ID" | tr -cd 'A-Za-z0-9._-')
  [ -z "$SAFE_SID" ] && SAFE_SID="unknown"
  TS=$(date +%s)

  # Track per-session state so subagents or other finished sessions don't flip active sessions green.
  if [ "$STATE" = "green" ]; then
    rm -f "$SESSIONS_DIR/$SAFE_SID"
  else
    printf '%s %s %s %s\n' "$STATE" "$TS" "$EVENT" "$SESSION_ID" > "$SESSIONS_DIR/$SAFE_SID"
  fi

  # Compute aggregate state across all non-stale active sessions (priority: orange > red > green).
  AGG_STATE="green"
  AGG_EVENT="$EVENT"
  AGG_SID="$SESSION_ID"
  for sf in "$SESSIONS_DIR"/*; do
    [ -f "$sf" ] || continue
    read -r s_state s_ts s_event s_sid < "$sf"
    if [ -z "$s_ts" ] || [ $((TS - s_ts)) -gt "$STALE_SECONDS" ]; then
      rm -f "$sf"
      continue
    fi
    if [ "$s_state" = "orange" ]; then
      AGG_STATE="orange"
      AGG_EVENT="$s_event"
      AGG_SID="$s_sid"
    elif [ "$s_state" = "red" ] && [ "$AGG_STATE" != "orange" ]; then
      AGG_STATE="red"
      AGG_EVENT="$s_event"
      AGG_SID="$s_sid"
    fi
  done

  cat > "$STATUS_DIR/status.json.tmp" <<EOF
{"state":"$AGG_STATE","event":"$AGG_EVENT","session_id":"$AGG_SID","ts":$TS}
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
