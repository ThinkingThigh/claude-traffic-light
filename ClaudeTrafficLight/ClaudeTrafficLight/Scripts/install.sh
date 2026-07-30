#!/usr/bin/env bash
# install.sh — Install Claude Traffic Light hook scripts.
# Run once from the project Scripts directory.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WIDGET_DIR="${CLAUDE_WIDGET_DIR:-$HOME/.claude_widget}"

echo "Installing Claude Traffic Light scripts to $WIDGET_DIR ..."
mkdir -p "$WIDGET_DIR"

cp "$SCRIPT_DIR/update_status.sh" "$WIDGET_DIR/update_status.sh"
chmod +x "$WIDGET_DIR/update_status.sh"

echo ""
echo "Done. Next step:"
echo "  Merge the contents of settings_template.json into ~/.claude/settings.json"
echo "  (or copy it there if you don't have one yet)"
echo ""
echo "  settings_template.json is at: $SCRIPT_DIR/settings_template.json"
