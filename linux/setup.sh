#!/usr/bin/env bash
# Claude Code Auto-Updater — Linux Setup (systemd)
# Refs: SPEC-001, SPEC-002
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_FILE="$PROJECT_DIR/config.env"

# ─── Load config ────────────────────────────────────────
if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "Error: config.env not found."
    echo "Run: cp config.env.example config.env"
    exit 1
fi

# shellcheck source=/dev/null
source "$CONFIG_FILE"

# Defaults
SERVICE_NAME="${SERVICE_NAME:-claude-code-always-on}"
UPDATE_HOUR="${UPDATE_HOUR:-4}"
CLAUDE_WORKING_DIR="${CLAUDE_WORKING_DIR:-$HOME/claude-workspace}"

# Expand ~ and $HOME in CLAUDE_WORKING_DIR (without eval for safety)
CLAUDE_WORKING_DIR="${CLAUDE_WORKING_DIR/#\~/$HOME}"
CLAUDE_WORKING_DIR="${CLAUDE_WORKING_DIR/\$HOME/$HOME}"

if [[ -z "${CLAUDE_COMMAND:-}" ]]; then
    echo "Error: CLAUDE_COMMAND is not set in config.env"
    exit 1
fi

# ─── Validate prerequisites ─────────────────────────────
if ! command -v claude &>/dev/null; then
    echo "Error: claude not found in PATH."
    echo "Install: npm install -g @anthropic-ai/claude-code"
    exit 1
fi

if ! command -v systemctl &>/dev/null; then
    echo "Error: systemctl not found. This script requires systemd."
    exit 1
fi

CLAUDE_FULL_PATH="$(command -v claude)"
NPM_GLOBAL_BIN="$(dirname "$(command -v npm)")"
UPDATE_SCRIPT="$PROJECT_DIR/scripts/update-claude.sh"

# ─── Directories ────────────────────────────────────────
SYSTEMD_USER_DIR="$HOME/.config/systemd/user"
LOG_DIR="$HOME/.local/share/claude-code/logs"

mkdir -p "$SYSTEMD_USER_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$CLAUDE_WORKING_DIR"

# Save claude path for update script fallback
echo "$CLAUDE_FULL_PATH" > "$LOG_DIR/claude-path"

# ─── Stop existing service (idempotent) ─────────────────
systemctl --user stop "$SERVICE_NAME" 2>/dev/null || true
systemctl --user stop "${SERVICE_NAME}-updater.timer" 2>/dev/null || true

# ─── Generate main service unit ─────────────────────────
cat > "$SYSTEMD_USER_DIR/${SERVICE_NAME}.service" <<EOF
[Unit]
Description=Claude Code Always-On Service (${SERVICE_NAME})

[Service]
Type=simple
ExecStart=/bin/bash -c '${CLAUDE_COMMAND}'
WorkingDirectory=${CLAUDE_WORKING_DIR}
Restart=always
RestartSec=5
Environment=PATH=/usr/local/bin:/usr/bin:/bin:${NPM_GLOBAL_BIN}
Environment=HOME=${HOME}
Environment=NODE_ENV=production

[Install]
WantedBy=default.target
EOF

# ─── Generate updater service unit ──────────────────────
cat > "$SYSTEMD_USER_DIR/${SERVICE_NAME}-updater.service" <<EOF
[Unit]
Description=Claude Code Updater (${SERVICE_NAME})

[Service]
Type=oneshot
ExecStart=/bin/bash ${UPDATE_SCRIPT}
Environment=PATH=/usr/local/bin:/usr/bin:/bin:${NPM_GLOBAL_BIN}
Environment=HOME=${HOME}
EOF

# ─── Generate updater timer unit ────────────────────────
cat > "$SYSTEMD_USER_DIR/${SERVICE_NAME}-updater.timer" <<EOF
[Unit]
Description=Claude Code Update Timer (${SERVICE_NAME})

[Timer]
OnCalendar=*-*-* ${UPDATE_HOUR}:00:00
Persistent=true

[Install]
WantedBy=timers.target
EOF

# ─── Enable and start ──────────────────────────────────
systemctl --user daemon-reload

systemctl --user enable --now "$SERVICE_NAME.service"
systemctl --user enable --now "${SERVICE_NAME}-updater.timer"

# ─── Enable linger ─────────────────────────────────────
if command -v loginctl &>/dev/null; then
    loginctl enable-linger "$USER" 2>/dev/null || true
fi

# ─── Report ────────────────────────────────────────────
echo ""
echo "╔══════════════════════════════════════════════╗"
echo "║   Claude Code Auto-Updater — Linux Setup    ║"
echo "╠══════════════════════════════════════════════╣"
echo "║  Service:  $SERVICE_NAME"
echo "║  Command:  $CLAUDE_COMMAND"
echo "║  WorkDir:  $CLAUDE_WORKING_DIR"
echo "║  Update:   Daily at ${UPDATE_HOUR}:00"
echo "║  Claude:   $CLAUDE_FULL_PATH"
echo "╠══════════════════════════════════════════════╣"
echo "║  Status commands:                            ║"
echo "║  systemctl --user status $SERVICE_NAME"
echo "║  systemctl --user list-timers"
echo "║  journalctl --user -u $SERVICE_NAME -f"
echo "╚══════════════════════════════════════════════╝"
echo ""
echo "Setup complete."
