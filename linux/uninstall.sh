#!/usr/bin/env bash
# Claude Code Auto-Updater — Linux Uninstall (systemd)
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
SYSTEMD_USER_DIR="$HOME/.config/systemd/user"
LOG_DIR="$HOME/.local/share/claude-code/logs"

# ─── Stop and disable services ──────────────────────────
echo "Stopping services..."

systemctl --user stop "${SERVICE_NAME}-updater.timer" 2>/dev/null || true
systemctl --user disable "${SERVICE_NAME}-updater.timer" 2>/dev/null || true

systemctl --user stop "${SERVICE_NAME}-updater.service" 2>/dev/null || true
systemctl --user disable "${SERVICE_NAME}-updater.service" 2>/dev/null || true

systemctl --user stop "${SERVICE_NAME}.service" 2>/dev/null || true
systemctl --user disable "${SERVICE_NAME}.service" 2>/dev/null || true

# ─── Remove unit files ─────────────────────────────────
echo "Removing unit files..."

rm -f "$SYSTEMD_USER_DIR/${SERVICE_NAME}.service"
rm -f "$SYSTEMD_USER_DIR/${SERVICE_NAME}-updater.service"
rm -f "$SYSTEMD_USER_DIR/${SERVICE_NAME}-updater.timer"

systemctl --user daemon-reload

# ─── Report ────────────────────────────────────────────
echo ""
echo "Uninstall complete."
echo ""
if [[ -d "$LOG_DIR" ]]; then
    echo "Log files preserved at: $LOG_DIR"
    echo "To remove logs: rm -rf $LOG_DIR"
fi
