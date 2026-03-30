# Claude Code Auto-Updater — Windows Status CLI
# Refs: SPEC-003

param(
    [int]$Log = 1
)

$ErrorActionPreference = "SilentlyContinue"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectDir = Split-Path -Parent $ScriptDir
$ConfigPath = Join-Path $ProjectDir "config.env"

# ─── Load config ────────────────────────────────────────
$ServiceName = "claude-code-always-on"
$ClaudeCommand = "N/A"
$WorkDir = "N/A"
$UpdateHour = 4

if (Test-Path $ConfigPath) {
    Get-Content $ConfigPath | ForEach-Object {
        $line = $_.Trim()
        if ($line -and -not $line.StartsWith("#") -and $line -match '^([A-Z_]+)=(.*)$') {
            $key = $Matches[1]
            $value = $Matches[2].Trim('"').Trim("'")
            switch ($key) {
                "SERVICE_NAME"      { $ServiceName = $value }
                "CLAUDE_COMMAND"    { $ClaudeCommand = $value }
                "CLAUDE_WORKING_DIR"{ $WorkDir = $value -replace '\$HOME', $env:USERPROFILE }
                "UPDATE_HOUR"       { $UpdateHour = [int]$value }
            }
        }
    }
}

$LogDir = Join-Path $env:LOCALAPPDATA "claude-code\logs"
$LogFile = Join-Path $LogDir "updater.log"
$watchdogTaskName = "$ServiceName-watchdog"
$updaterTaskName = "$ServiceName-updater"

# ─── Service status ────────────────────────────────────
$ServiceStatus = "Not installed"
$ServicePID = ""

$task = Get-ScheduledTask -TaskName $watchdogTaskName -ErrorAction SilentlyContinue
if ($task) {
    if ($task.State -eq "Running") {
        $ServiceStatus = "Running"
        # Try to find claude process PID
        $proc = Get-Process -Name "claude" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($proc) { $ServicePID = $proc.Id }
    } else {
        $ServiceStatus = "Stopped"
    }
}

# ─── Version ───────────────────────────────────────────
$ClaudeVersion = "N/A"
$claudeCmd = Get-Command claude -ErrorAction SilentlyContinue
if ($claudeCmd) {
    $versionOutput = & claude --version 2>&1 | Out-String
    if ($versionOutput -match '(\d+\.\d+\.\d+)') {
        $ClaudeVersion = $Matches[1]
    }
}

# ─── Update history ───────────────────────────────────
$LastUpdate = "No update history"
if (Test-Path $LogFile) {
    $lines = Get-Content $LogFile -Tail $Log -ErrorAction SilentlyContinue
    if ($lines) {
        $LastUpdate = $lines -join "`n"
    }
}

# ─── Truncate command for display ──────────────────────
$CommandDisplay = $ClaudeCommand
if ($CommandDisplay.Length -gt 35) {
    $CommandDisplay = $CommandDisplay.Substring(0, 32) + "..."
}

# ─── Display ───────────────────────────────────────────
Write-Host ""
Write-Host "========================================"
Write-Host "  Claude Code Auto-Updater Status"
Write-Host "========================================"

if ($ServiceStatus -eq "Running") {
    $pidDisplay = if ($ServicePID) { " (PID: $ServicePID)" } else { "" }
    Write-Host "  Service:  Running$pidDisplay"
} elseif ($ServiceStatus -eq "Not installed") {
    Write-Host "  Service:  Not installed"
} else {
    Write-Host "  Service:  Stopped"
}

Write-Host "  Version:  $ClaudeVersion"
Write-Host "  Platform: Windows (Task Scheduler)"
Write-Host "----------------------------------------"
Write-Host "  Last Update Check"

if ($LastUpdate -eq "No update history") {
    Write-Host "  No update history"
} else {
    $LastUpdate -split "`n" | ForEach-Object { Write-Host "  $_" }
}

Write-Host "----------------------------------------"
Write-Host "  Config"
Write-Host "  Command:  $CommandDisplay"
Write-Host "  WorkDir:  $WorkDir"
Write-Host "  Schedule: Daily at ${UpdateHour}:00"
Write-Host "========================================"
Write-Host ""

if ($ServiceStatus -eq "Not installed") {
    Write-Host "Run setup to install the service:"
    Write-Host "  .\windows\setup.ps1"
    Write-Host ""
}
