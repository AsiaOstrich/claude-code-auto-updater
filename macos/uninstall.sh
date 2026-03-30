#!/usr/bin/env bash
# Claude Code Auto-Updater — macOS Uninstall (launchd)
# Refs: SPEC-001
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_FILE="$PROJECT_DIR/config.env"

# ─── Load config ────────────────────────────────────────
if [[ -f "$CONFIG_FILE" ]]; then
    # shellcheck source=/dev/null
    source "$CONFIG_FILE"
fi

SERVICE_NAME="${SERVICE_NAME:-claude-code-always-on}"
SERVICE_LABEL="com.${SERVICE_NAME}"
UPDATER_LABEL="com.${SERVICE_NAME}-updater"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
LOG_DIR="$HOME/Library/Logs/claude-code"

# ─── Unload agents ─────────────────────────────────────
echo "Unloading agents..."

launchctl bootout "gui/$(id -u)/$UPDATER_LABEL" 2>/dev/null || true
launchctl bootout "gui/$(id -u)/$SERVICE_LABEL" 2>/dev/null || true

# ─── Remove plist files ────────────────────────────────
echo "Removing plist files..."

rm -f "$LAUNCH_AGENTS_DIR/${SERVICE_LABEL}.plist"
rm -f "$LAUNCH_AGENTS_DIR/${UPDATER_LABEL}.plist"

# ─── Report ────────────────────────────────────────────
echo ""
echo "Uninstall complete."
echo ""
if [[ -d "$LOG_DIR" ]]; then
    echo "Log files preserved at: $LOG_DIR"
    echo "To remove logs: rm -rf $LOG_DIR"
fi
