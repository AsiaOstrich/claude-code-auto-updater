#!/usr/bin/env bash
# Claude Code Auto-Updater — macOS Setup (launchd)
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

CLAUDE_FULL_PATH="$(command -v claude)"
UPDATE_SCRIPT="$PROJECT_DIR/scripts/update-claude.sh"
SERVICE_LABEL="com.${SERVICE_NAME}"
UPDATER_LABEL="com.${SERVICE_NAME}-updater"

# ─── Directories ────────────────────────────────────────
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
LOG_DIR="$HOME/Library/Logs/claude-code"

mkdir -p "$LAUNCH_AGENTS_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$CLAUDE_WORKING_DIR"

# Save claude path for update script fallback
echo "$CLAUDE_FULL_PATH" > "$LOG_DIR/claude-path"

# ─── Unload existing agents (idempotent) ────────────────
launchctl bootout "gui/$(id -u)/$SERVICE_LABEL" 2>/dev/null || true
launchctl bootout "gui/$(id -u)/$UPDATER_LABEL" 2>/dev/null || true

# ─── Generate main service plist ────────────────────────
cat > "$LAUNCH_AGENTS_DIR/${SERVICE_LABEL}.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${SERVICE_LABEL}</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>-c</string>
        <string>${CLAUDE_COMMAND}</string>
    </array>
    <key>WorkingDirectory</key>
    <string>${CLAUDE_WORKING_DIR}</string>
    <key>KeepAlive</key>
    <true/>
    <key>RunAtLoad</key>
    <true/>
    <key>ThrottleInterval</key>
    <integer>5</integer>
    <key>StandardOutPath</key>
    <string>${LOG_DIR}/service.log</string>
    <key>StandardErrorPath</key>
    <string>${LOG_DIR}/service.err.log</string>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>/usr/local/bin:/usr/bin:/bin:/opt/homebrew/bin</string>
        <key>HOME</key>
        <string>${HOME}</string>
    </dict>
</dict>
</plist>
EOF

# ─── Generate updater plist ─────────────────────────────
cat > "$LAUNCH_AGENTS_DIR/${UPDATER_LABEL}.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${UPDATER_LABEL}</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>${UPDATE_SCRIPT}</string>
    </array>
    <key>StartCalendarInterval</key>
    <dict>
        <key>Hour</key>
        <integer>${UPDATE_HOUR}</integer>
        <key>Minute</key>
        <integer>0</integer>
    </dict>
    <key>StandardOutPath</key>
    <string>${LOG_DIR}/updater-stdout.log</string>
    <key>StandardErrorPath</key>
    <string>${LOG_DIR}/updater-stderr.log</string>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>/usr/local/bin:/usr/bin:/bin:/opt/homebrew/bin</string>
        <key>HOME</key>
        <string>${HOME}</string>
    </dict>
</dict>
</plist>
EOF

# ─── Load agents ───────────────────────────────────────
launchctl bootstrap "gui/$(id -u)" "$LAUNCH_AGENTS_DIR/${SERVICE_LABEL}.plist"
launchctl bootstrap "gui/$(id -u)" "$LAUNCH_AGENTS_DIR/${UPDATER_LABEL}.plist"

# ─── Report ────────────────────────────────────────────
echo ""
echo "╔══════════════════════════════════════════════╗"
echo "║   Claude Code Auto-Updater — macOS Setup    ║"
echo "╠══════════════════════════════════════════════╣"
echo "║  Service:  $SERVICE_LABEL"
echo "║  Updater:  $UPDATER_LABEL"
echo "║  Command:  $CLAUDE_COMMAND"
echo "║  WorkDir:  $CLAUDE_WORKING_DIR"
echo "║  Update:   Daily at ${UPDATE_HOUR}:00"
echo "║  Claude:   $CLAUDE_FULL_PATH"
echo "╠══════════════════════════════════════════════╣"
echo "║  Status commands:                            ║"
echo "║  launchctl list | grep $SERVICE_NAME"
echo "║  tail -f $LOG_DIR/service.log"
echo "╚══════════════════════════════════════════════╝"
echo ""
echo "Setup complete."
