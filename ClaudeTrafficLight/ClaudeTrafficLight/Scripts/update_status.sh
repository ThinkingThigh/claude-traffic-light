#!/usr/bin/env bash
# update_status.sh — Write Claude Code status to the widget's status file.
# Usage: update_status.sh <state> [message]
# States: idle | thinking | pending | offline

set -euo pipefail

STATE="${1:-idle}"
MESSAGE="${2:-}"
WIDGET_DIR="${CLAUDE_WIDGET_DIR:-$HOME/.claude_widget}"
STATUS_FILE="$WIDGET_DIR/status.json"

case "$STATE" in
    idle|thinking|pending|offline) ;;
    *) echo "update_status.sh: invalid state '$STATE'" >&2; exit 1 ;;
esac

mkdir -p "$WIDGET_DIR"

TIMESTAMP=$(date "+%Y-%m-%d %H:%M:%S")
TMP_FILE=$(mktemp "$WIDGET_DIR/.status.XXXXXX.json")

# Escape any double-quotes in MESSAGE
SAFE_MSG="${MESSAGE//\"/\\\"}"

printf '{"state":"%s","update_time":"%s","message":"%s"}\n' \
    "$STATE" "$TIMESTAMP" "$SAFE_MSG" > "$TMP_FILE"

# Atomic rename — prevents the widget from reading a partial file
mv "$TMP_FILE" "$STATUS_FILE"
