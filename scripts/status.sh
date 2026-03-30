#!/usr/bin/env bash
# Claude Code Auto-Updater — Status CLI (macOS + Linux)
# Refs: SPEC-003
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_FILE="$PROJECT_DIR/config.env"

# ─── Parse arguments ────────────────────────────────────
LOG_LINES=1
for arg in "$@"; do
    case "$arg" in
        --log)
            shift_next=true
            ;;
        --help|-h)
            echo "Usage: $0 [--log N]"
            echo "  --log N  Show last N update log entries (default: 1)"
            exit 0
            ;;
        *)
            if [[ "${shift_next:-}" == true ]]; then
                LOG_LINES="$arg"
                shift_next=false
            fi
            ;;
    esac
done

# Handle --log N (positional after flag)
if [[ "${1:-}" == "--log" ]]; then
    LOG_LINES="${2:-1}"
fi

# ─── Load config ────────────────────────────────────────
if [[ -f "$CONFIG_FILE" ]]; then
    # shellcheck source=/dev/null
    source "$CONFIG_FILE"
fi

SERVICE_NAME="${SERVICE_NAME:-claude-code-always-on}"
CLAUDE_COMMAND="${CLAUDE_COMMAND:-N/A}"
CLAUDE_WORKING_DIR="${CLAUDE_WORKING_DIR:-N/A}"
UPDATE_HOUR="${UPDATE_HOUR:-4}"

# ─── Platform detection ─────────────────────────────────
detect_platform() {
    case "$(uname -s)" in
        Linux*)  echo "linux" ;;
        Darwin*) echo "macos" ;;
        *)       echo "unsupported" ;;
    esac
}

PLATFORM="$(detect_platform)"

# ─── Log directory ──────────────────────────────────────
case "$PLATFORM" in
    linux)  LOG_DIR="$HOME/.local/share/claude-code/logs" ;;
    macos)  LOG_DIR="$HOME/Library/Logs/claude-code" ;;
    *)      LOG_DIR="" ;;
esac

LOG_FILE="$LOG_DIR/updater.log"

# ─── Service status query ──────────────────────────────
SERVICE_STATUS="Not installed"
SERVICE_PID=""
SERVICE_UPTIME=""
PLATFORM_DISPLAY="Unknown"

case "$PLATFORM" in
    linux)
        PLATFORM_DISPLAY="Linux (systemd)"
        if systemctl --user is-active "$SERVICE_NAME" &>/dev/null; then
            active_state="$(systemctl --user is-active "$SERVICE_NAME" 2>/dev/null || true)"
            if [[ "$active_state" == "active" ]]; then
                SERVICE_STATUS="Running"
                SERVICE_PID="$(systemctl --user show "$SERVICE_NAME" --property=MainPID --value 2>/dev/null || true)"
                # Calculate uptime
                active_since="$(systemctl --user show "$SERVICE_NAME" --property=ActiveEnterTimestamp --value 2>/dev/null || true)"
                if [[ -n "$active_since" ]] && [[ "$active_since" != "n/a" ]]; then
                    active_epoch="$(date -d "$active_since" +%s 2>/dev/null || true)"
                    if [[ -n "$active_epoch" ]]; then
                        now_epoch="$(date +%s)"
                        diff=$((now_epoch - active_epoch))
                        days=$((diff / 86400))
                        hours=$(( (diff % 86400) / 3600 ))
                        mins=$(( (diff % 3600) / 60 ))
                        SERVICE_UPTIME="${days}d ${hours}h ${mins}m"
                    fi
                fi
            else
                SERVICE_STATUS="Stopped"
            fi
        elif systemctl --user list-unit-files "${SERVICE_NAME}.service" &>/dev/null 2>&1; then
            unit_state="$(systemctl --user list-unit-files "${SERVICE_NAME}.service" --no-legend 2>/dev/null | awk '{print $2}')"
            if [[ -n "$unit_state" ]]; then
                SERVICE_STATUS="Stopped"
            fi
        fi
        ;;
    macos)
        PLATFORM_DISPLAY="macOS (launchd)"
        SERVICE_LABEL="com.${SERVICE_NAME}"
        launchctl_output="$(launchctl list "$SERVICE_LABEL" 2>/dev/null || true)"
        if [[ -n "$launchctl_output" ]]; then
            pid_field="$(echo "$launchctl_output" | awk 'NR==1{print $1}')"
            if [[ "$pid_field" =~ ^[0-9]+$ ]]; then
                SERVICE_STATUS="Running"
                SERVICE_PID="$pid_field"
            else
                SERVICE_STATUS="Stopped"
            fi
        elif [[ -f "$HOME/Library/LaunchAgents/${SERVICE_LABEL}.plist" ]]; then
            SERVICE_STATUS="Stopped"
        fi
        ;;
esac

# ─── Version ───────────────────────────────────────────
CLAUDE_VERSION="N/A"
if command -v claude &>/dev/null; then
    CLAUDE_VERSION="$(claude --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1 || true)"
    if [[ -z "$CLAUDE_VERSION" ]]; then
        CLAUDE_VERSION="N/A"
    fi
fi

# ─── Update history ───────────────────────────────────
LAST_UPDATE="No update history"
if [[ -f "$LOG_FILE" ]] && [[ -s "$LOG_FILE" ]]; then
    LAST_UPDATE="$(tail -n "$LOG_LINES" "$LOG_FILE")"
fi

# ─── Truncate long command for display ──────────────────
COMMAND_DISPLAY="$CLAUDE_COMMAND"
if [[ ${#COMMAND_DISPLAY} -gt 35 ]]; then
    COMMAND_DISPLAY="${COMMAND_DISPLAY:0:32}..."
fi

# ─── Display ───────────────────────────────────────────
echo ""
echo "╔══════════════════════════════════════╗"
echo "║   Claude Code Auto-Updater Status   ║"
echo "╠══════════════════════════════════════╣"

if [[ "$SERVICE_STATUS" == "Running" ]]; then
    echo "║  Service:  Running (PID: $SERVICE_PID)"
elif [[ "$SERVICE_STATUS" == "Not installed" ]]; then
    echo "║  Service:  Not installed"
else
    echo "║  Service:  Stopped"
fi

echo "║  Version:  $CLAUDE_VERSION"

if [[ -n "$SERVICE_UPTIME" ]]; then
    echo "║  Uptime:   $SERVICE_UPTIME"
fi

echo "║  Platform: $PLATFORM_DISPLAY"
echo "╠══════════════════════════════════════╣"
echo "║  Last Update Check"

if [[ "$LAST_UPDATE" == "No update history" ]]; then
    echo "║  No update history"
else
    while IFS= read -r line; do
        echo "║  $line"
    done <<< "$LAST_UPDATE"
fi

echo "╠══════════════════════════════════════╣"
echo "║  Config"
echo "║  Command:  $COMMAND_DISPLAY"
echo "║  WorkDir:  $CLAUDE_WORKING_DIR"
echo "║  Schedule: Daily at ${UPDATE_HOUR}:00"
echo "╚══════════════════════════════════════╝"
echo ""

if [[ "$SERVICE_STATUS" == "Not installed" ]]; then
    echo "Run setup to install the service:"
    case "$PLATFORM" in
        linux)  echo "  ./linux/setup.sh" ;;
        macos)  echo "  ./macos/setup.sh" ;;
    esac
    echo ""
fi
