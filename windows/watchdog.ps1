# Claude Code Auto-Updater — Windows Watchdog
# Refs: SPEC-001
# Keeps Claude Code running; restarts on exit. Stops when sentinel file is detected.

param(
    [string]$ConfigPath
)

$ErrorActionPreference = "Stop"

# ─── Load config ────────────────────────────────────────
if (-not $ConfigPath) {
    $ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
    $ProjectDir = Split-Path -Parent $ScriptDir
    $ConfigPath = Join-Path $ProjectDir "config.env"
}

if (-not (Test-Path $ConfigPath)) {
    Write-Error "config.env not found at $ConfigPath"
    exit 1
}

# Parse config.env
$config = @{}
Get-Content $ConfigPath | ForEach-Object {
    $line = $_.Trim()
    if ($line -and -not $line.StartsWith("#")) {
        if ($line -match '^([A-Z_]+)=(.*)$') {
            $key = $Matches[1]
            $value = $Matches[2].Trim('"').Trim("'")
            # Expand $HOME and %USERPROFILE%
            $value = $value -replace '\$HOME', $env:USERPROFILE
            $value = $value -replace '%USERPROFILE%', $env:USERPROFILE
            $config[$key] = $value
        }
    }
}

$ClaudeCommand = $config["CLAUDE_COMMAND"]
$WorkDir = $config["CLAUDE_WORKING_DIR"]
$ServiceName = if ($config["SERVICE_NAME"]) { $config["SERVICE_NAME"] } else { "claude-code-always-on" }

if (-not $ClaudeCommand) {
    Write-Error "CLAUDE_COMMAND is not set in config.env"
    exit 1
}

if (-not $WorkDir) { $WorkDir = $env:USERPROFILE }
if (-not (Test-Path $WorkDir)) { New-Item -ItemType Directory -Path $WorkDir -Force | Out-Null }

# ─── Log setup ──────────────────────────────────────────
$LogDir = Join-Path $env:LOCALAPPDATA "claude-code\logs"
if (-not (Test-Path $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }

$LogFile = Join-Path $LogDir "service.log"
$SentinelFile = Join-Path $LogDir ".stop-watchdog"

function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $line = "[$timestamp] $Message"
    Add-Content -Path $LogFile -Value $line
    Write-Host $line
}

# ─── Clean sentinel if left over from previous run ──────
if (Test-Path $SentinelFile) {
    Remove-Item $SentinelFile -Force
}

# ─── Watchdog loop ──────────────────────────────────────
Write-Log "Watchdog started for: $ClaudeCommand"

while (-not (Test-Path $SentinelFile)) {
    Write-Log "Starting Claude Code process..."

    try {
        # Split command into executable and arguments
        $parts = $ClaudeCommand -split ' ', 2
        $exe = $parts[0]
        $args = if ($parts.Length -gt 1) { $parts[1] } else { "" }

        $processInfo = New-Object System.Diagnostics.ProcessStartInfo
        $processInfo.FileName = $exe
        $processInfo.Arguments = $args
        $processInfo.WorkingDirectory = $WorkDir
        $processInfo.UseShellExecute = $false

        $process = [System.Diagnostics.Process]::Start($processInfo)
        $process.WaitForExit()
        $exitCode = $process.ExitCode

        Write-Log "Process exited with code $exitCode"
    }
    catch {
        Write-Log "ERROR: Failed to start process: $_"
    }

    # Check sentinel before sleeping
    if (Test-Path $SentinelFile) {
        break
    }

    Write-Log "Restarting in 5 seconds..."
    Start-Sleep -Seconds 5
}

# ─── Clean exit ─────────────────────────────────────────
Write-Log "Sentinel detected, watchdog stopping."
if (Test-Path $SentinelFile) {
    Remove-Item $SentinelFile -Force
}
