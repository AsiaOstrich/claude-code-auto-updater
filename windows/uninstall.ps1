# Claude Code Auto-Updater — Windows Uninstall (Task Scheduler)
# Refs: SPEC-001
# Run with: powershell -ExecutionPolicy Bypass -File uninstall.ps1

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectDir = Split-Path -Parent $ScriptDir
$ConfigPath = Join-Path $ProjectDir "config.env"

# ─── Load config ────────────────────────────────────────
$ServiceName = "claude-code-always-on"
if (Test-Path $ConfigPath) {
    Get-Content $ConfigPath | ForEach-Object {
        $line = $_.Trim()
        if ($line -match '^SERVICE_NAME=(.*)$') {
            $ServiceName = $Matches[1].Trim('"').Trim("'")
        }
    }
}

$watchdogTaskName = "$ServiceName-watchdog"
$updaterTaskName = "$ServiceName-updater"
$LogDir = Join-Path $env:LOCALAPPDATA "claude-code\logs"
$sentinelFile = Join-Path $LogDir ".stop-watchdog"

# ─── Stop watchdog via sentinel ─────────────────────────
Write-Host "Stopping watchdog..."

$existingTask = Get-ScheduledTask -TaskName $watchdogTaskName -ErrorAction SilentlyContinue
if ($existingTask -and $existingTask.State -eq "Running") {
    if (-not (Test-Path $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }
    New-Item -ItemType File -Path $sentinelFile -Force | Out-Null

    $waited = 0
    while ($waited -lt 30) {
        Start-Sleep -Seconds 2
        $waited += 2
        $task = Get-ScheduledTask -TaskName $watchdogTaskName -ErrorAction SilentlyContinue
        if (-not $task -or $task.State -ne "Running") { break }
    }

    if ($waited -ge 30) {
        Write-Host "WARN: Watchdog did not stop within 30s, force stopping..."
        Stop-ScheduledTask -TaskName $watchdogTaskName -ErrorAction SilentlyContinue
    }

    Remove-Item $sentinelFile -Force -ErrorAction SilentlyContinue
}

# ─── Remove scheduled tasks ────────────────────────────
Write-Host "Removing scheduled tasks..."

Unregister-ScheduledTask -TaskName $watchdogTaskName -Confirm:$false -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName $updaterTaskName -Confirm:$false -ErrorAction SilentlyContinue

# ─── Report ────────────────────────────────────────────
Write-Host ""
Write-Host "Uninstall complete."
Write-Host ""
if (Test-Path $LogDir) {
    Write-Host "Log files preserved at: $LogDir"
    Write-Host "To remove logs: Remove-Item -Recurse -Force '$LogDir'"
}
