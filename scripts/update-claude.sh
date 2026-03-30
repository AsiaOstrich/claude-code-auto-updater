#!/usr/bin/env bash
# Claude Code Auto-Updater — Update Script (macOS + Linux)
# Refs: SPEC-002
set -euo pipefail

# ─── Constants ──────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_FILE="$PROJECT_DIR/config.env"

# ─── Parse arguments ────────────────────────────────────
DRY_RUN=false
for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=true ;;
        --help|-h)
            echo "Usage: $0 [--dry-run]"
            echo "  --dry-run  Check for updates without installing"
            exit 0
            ;;
        *)
            echo "Unknown argument: $arg"
            echo "Usage: $0 [--dry-run]"
            exit 1
            ;;
    esac
done

# ─── Load config ────────────────────────────────────────
if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "Error: config.env not found at $CONFIG_FILE"
    echo "Run: cp config.env.example config.env"
    exit 1
fi

# shellcheck source=/dev/null
source "$CONFIG_FILE"

# Defaults
SERVICE_NAME="${SERVICE_NAME:-claude-code-always-on}"
LOG_RETENTION_DAYS="${LOG_RETENTION_DAYS:-30}"
PIN_VERSION="${PIN_VERSION:-}"
MAX_VERSION="${MAX_VERSION:-}"
PRE_UPDATE_HOOK="${PRE_UPDATE_HOOK:-}"
POST_UPDATE_HOOK="${POST_UPDATE_HOOK:-}"

# ─── Platform detection ─────────────────────────────────
detect_platform() {
    case "$(uname -s)" in
        Linux*)  echo "linux" ;;
        Darwin*) echo "macos" ;;
        *)       echo "unsupported" ;;
    esac
}

PLATFORM="$(detect_platform)"

# ─── Log setup ──────────────────────────────────────────
case "$PLATFORM" in
    linux)
        LOG_DIR="${HOME}/.local/share/claude-code/logs"
        ;;
    macos)
        LOG_DIR="${HOME}/Library/Logs/claude-code"
        ;;
    *)
        echo "Error: Unsupported platform. Use update-claude.ps1 for Windows."
        exit 1
        ;;
esac

mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/updater.log"

log_msg() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] $1"
    echo "$msg" >> "$LOG_FILE"
    echo "$msg"
}

# ─── Log rotation (runs FIRST, before anything else) ────
if [[ "$LOG_RETENTION_DAYS" -gt 0 ]]; then
    find "$LOG_DIR" -name "*.log" -type f -mtime +"$LOG_RETENTION_DAYS" -delete 2>/dev/null || true
fi

# ─── Find claude binary ────────────────────────────────
CLAUDE_PATH_FILE="$LOG_DIR/claude-path"

find_claude() {
    # 1. Try PATH
    if command -v claude &>/dev/null; then
        command -v claude
        return 0
    fi
    # 2. Fallback: saved path from setup
    if [[ -f "$CLAUDE_PATH_FILE" ]] && [[ -x "$(cat "$CLAUDE_PATH_FILE")" ]]; then
        cat "$CLAUDE_PATH_FILE"
        return 0
    fi
    return 1
}

CLAUDE_BIN="$(find_claude)" || {
    log_msg "ERROR: claude not found in PATH or $CLAUDE_PATH_FILE"
    exit 1
}

# ─── Find npm binary ───────────────────────────────────
NPM_BIN=""
if command -v npm &>/dev/null; then
    NPM_BIN="$(command -v npm)"
else
    log_msg "ERROR: npm not found in PATH"
    exit 1
fi

# ─── Version comparison (pure bash, no sort -V) ────────
# Returns 0 if $1 > $2, 1 otherwise
version_gt() {
    local IFS=.
    local i v1=($1) v2=($2)
    for ((i = 0; i < ${#v1[@]} || i < ${#v2[@]}; i++)); do
        local n1=${v1[i]:-0}
        local n2=${v2[i]:-0}
        if ((n1 > n2)); then return 0; fi
        if ((n1 < n2)); then return 1; fi
    done
    return 1  # equal
}

# ─── Parse version from claude --version output ────────
parse_version() {
    "$1" --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1
}

# ─── npm view with retry ───────────────────────────────
npm_view_version() {
    local version=""
    local attempt=0
    while [[ $attempt -lt 2 ]]; do
        version="$("$NPM_BIN" view @anthropic-ai/claude-code version 2>/dev/null)" && break
        attempt=$((attempt + 1))
        if [[ $attempt -lt 2 ]]; then
            log_msg "WARN: npm view failed, retrying (attempt $((attempt + 1))/2)..."
            sleep 3
        fi
    done
    if [[ -z "$version" ]]; then
        return 1
    fi
    echo "$version"
}

# ─── Restart service ───────────────────────────────────
restart_service() {
    case "$PLATFORM" in
        linux)
            systemctl --user restart "$SERVICE_NAME" 2>/dev/null || true
            ;;
        macos)
            launchctl kickstart -k "gui/$(id -u)/com.${SERVICE_NAME}" 2>/dev/null || true
            ;;
    esac
}

# ─── Run hook ──────────────────────────────────────────
run_hook() {
    local hook_path="$1"
    local hook_name="$2"
    if [[ -n "$hook_path" ]] && [[ -x "$hook_path" ]]; then
        log_msg "Running $hook_name hook: $hook_path"
        "$hook_path" || log_msg "WARN: $hook_name hook exited with code $?"
    fi
}

# ─── Main logic ────────────────────────────────────────
CURRENT_VERSION="$(parse_version "$CLAUDE_BIN")"
if [[ -z "$CURRENT_VERSION" ]]; then
    log_msg "ERROR: Could not determine current claude version"
    exit 1
fi

# Determine target version
TARGET_VERSION=""
SKIP_REASON=""

if [[ -n "$PIN_VERSION" ]]; then
    # PIN_VERSION takes priority
    if [[ "$CURRENT_VERSION" == "$PIN_VERSION" ]]; then
        if [[ "$DRY_RUN" == true ]]; then
            echo "Already at pinned version $PIN_VERSION"
            exit 0
        fi
        log_msg "No update needed: $CURRENT_VERSION (pinned to $PIN_VERSION)"
        exit 0
    fi
    TARGET_VERSION="$PIN_VERSION"
else
    # Query latest version from npm
    LATEST_VERSION="$(npm_view_version)" || {
        log_msg "ERROR: Failed to query npm registry after 2 attempts"
        exit 1
    }

    if [[ "$CURRENT_VERSION" == "$LATEST_VERSION" ]]; then
        if [[ "$DRY_RUN" == true ]]; then
            echo "Already up to date: $CURRENT_VERSION"
            exit 0
        fi
        log_msg "No update needed: $CURRENT_VERSION is current"
        exit 0
    fi

    # Check MAX_VERSION
    if [[ -n "$MAX_VERSION" ]]; then
        if version_gt "$LATEST_VERSION" "$MAX_VERSION"; then
            if [[ "$DRY_RUN" == true ]]; then
                echo "New version $LATEST_VERSION available but exceeds MAX_VERSION $MAX_VERSION (current: $CURRENT_VERSION)"
                exit 0
            fi
            log_msg "Skipped: version $LATEST_VERSION exceeds MAX_VERSION $MAX_VERSION"
            exit 0
        fi
    fi

    TARGET_VERSION="$LATEST_VERSION"
fi

# ─── Dry-run mode: report and exit ─────────────────────
if [[ "$DRY_RUN" == true ]]; then
    echo "New version $TARGET_VERSION available (current: $CURRENT_VERSION)"
    exit 0
fi

# ─── Install update ────────────────────────────────────
run_hook "$PRE_UPDATE_HOOK" "pre-update"

log_msg "Updating: $CURRENT_VERSION → $TARGET_VERSION"

if ! "$NPM_BIN" install -g "@anthropic-ai/claude-code@${TARGET_VERSION}" 2>&1; then
    log_msg "ERROR: npm install failed for version $TARGET_VERSION"
    if [[ -n "$PIN_VERSION" ]]; then
        log_msg "ERROR: Pinned version $PIN_VERSION may not exist"
    fi
    run_hook "$POST_UPDATE_HOOK" "post-update"
    exit 1
fi

# Verify installation
NEW_VERSION="$(parse_version "$CLAUDE_BIN")"
if [[ "$NEW_VERSION" != "$TARGET_VERSION" ]]; then
    log_msg "WARN: Expected $TARGET_VERSION but got $NEW_VERSION after install"
fi

# Restart service
restart_service
log_msg "Updated: $CURRENT_VERSION → $NEW_VERSION, service restarted"

run_hook "$POST_UPDATE_HOOK" "post-update"
