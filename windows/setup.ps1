# Claude Code Auto-Updater — Windows Setup (Task Scheduler)
# Refs: SPEC-001, SPEC-002
# Run with: powershell -ExecutionPolicy Bypass -File setup.ps1

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectDir = Split-Path -Parent $ScriptDir
$ConfigPath = Join-Path $ProjectDir "config.env"

# ─── Load config ────────────────────────────────────────
if (-not (Test-Path $ConfigPath)) {
    Write-Error "config.env not found. Run: copy config.env.example config.env"
    exit 1
}

$config = @{}
Get-Content $ConfigPath | ForEach-Object {
    $line = $_.Trim()
    if ($line -and -not $line.StartsWith("#")) {
        if ($line -match '^([A-Z_]+)=(.*)$') {
            $key = $Matches[1]
            $value = $Matches[2].Trim('"').Trim("'")
            $value = $value -replace '\$HOME', $env:USERPROFILE
            $value = $value -replace '%USERPROFILE%', $env:USERPROFILE
            $config[$key] = $value
        }
    }
}

$ServiceName = if ($config["SERVICE_NAME"]) { $config["SERVICE_NAME"] } else { "claude-code-always-on" }
$UpdateHour = if ($config["UPDATE_HOUR"]) { [int]$config["UPDATE_HOUR"] } else { 4 }
$ClaudeCommand = $config["CLAUDE_COMMAND"]
$WorkDir = $config["CLAUDE_WORKING_DIR"]

if (-not $ClaudeCommand) {
    Write-Error "CLAUDE_COMMAND is not set in config.env"
    exit 1
}

if (-not $WorkDir) { $WorkDir = $env:USERPROFILE }
$WorkDir = [Environment]::ExpandEnvironmentVariables($WorkDir)

# ─── Validate prerequisites ─────────────────────────────
$claudePath = Get-Command claude -ErrorAction SilentlyContinue
if (-not $claudePath) {
    Write-Error "claude not found. Install: npm install -g @anthropic-ai/claude-code"
    exit 1
}

# ─── Directories ────────────────────────────────────────
$LogDir = Join-Path $env:LOCALAPPDATA "claude-code\logs"
if (-not (Test-Path $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }
if (-not (Test-Path $WorkDir)) { New-Item -ItemType Directory -Path $WorkDir -Force | Out-Null }

# Save claude path for update script fallback
$claudePath.Source | Out-File -FilePath (Join-Path $LogDir "claude-path") -Encoding utf8 -NoNewline

$WatchdogScript = Join-Path $ScriptDir "watchdog.ps1"
$UpdateScript = Join-Path $ProjectDir "scripts\update-claude.ps1"

# ─── Remove existing tasks (idempotent) ─────────────────
$watchdogTaskName = "$ServiceName-watchdog"
$updaterTaskName = "$ServiceName-updater"

# Stop watchdog via sentinel if running
$sentinelFile = Join-Path $LogDir ".stop-watchdog"
$existingTask = Get-ScheduledTask -TaskName $watchdogTaskName -ErrorAction SilentlyContinue
if ($existingTask -and $existingTask.State -eq "Running") {
    New-Item -ItemType File -Path $sentinelFile -Force | Out-Null
    Write-Host "Waiting for existing watchdog to stop..."
    $waited = 0
    while ($waited -lt 30) {
        Start-Sleep -Seconds 2
        $waited += 2
        $task = Get-ScheduledTask -TaskName $watchdogTaskName -ErrorAction SilentlyContinue
        if (-not $task -or $task.State -ne "Running") { break }
    }
    Remove-Item $sentinelFile -Force -ErrorAction SilentlyContinue
}

Unregister-ScheduledTask -TaskName $watchdogTaskName -Confirm:$false -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName $updaterTaskName -Confirm:$false -ErrorAction SilentlyContinue

# ─── Register watchdog task ─────────────────────────────
$watchdogAction = New-ScheduledTaskAction `
    -Execute "powershell.exe" `
    -Argument "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$WatchdogScript`" -ConfigPath `"$ConfigPath`""

$watchdogTrigger = New-ScheduledTaskTrigger -AtLogOn
$watchdogSettings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -RestartCount 3 `
    -RestartInterval (New-TimeSpan -Minutes 1)

Register-ScheduledTask `
    -TaskName $watchdogTaskName `
    -Action $watchdogAction `
    -Trigger $watchdogTrigger `
    -Settings $watchdogSettings `
    -Description "Claude Code Always-On Watchdog" | Out-Null

# Start watchdog immediately
Start-ScheduledTask -TaskName $watchdogTaskName

# ─── Register updater task ──────────────────────────────
$updaterAction = New-ScheduledTaskAction `
    -Execute "powershell.exe" `
    -Argument "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$UpdateScript`" -ConfigPath `"$ConfigPath`""

$updaterTrigger = New-ScheduledTaskTrigger -Daily -At "${UpdateHour}:00"
$updaterSettings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable

Register-ScheduledTask `
    -TaskName $updaterTaskName `
    -Action $updaterAction `
    -Trigger $updaterTrigger `
    -Settings $updaterSettings `
    -Description "Claude Code Auto-Updater" | Out-Null

# ─── Report ────────────────────────────────────────────
Write-Host ""
Write-Host "============================================"
Write-Host "  Claude Code Auto-Updater - Windows Setup  "
Write-Host "============================================"
Write-Host "  Watchdog: $watchdogTaskName"
Write-Host "  Updater:  $updaterTaskName"
Write-Host "  Command:  $ClaudeCommand"
Write-Host "  WorkDir:  $WorkDir"
Write-Host "  Update:   Daily at ${UpdateHour}:00"
Write-Host "  Logs:     $LogDir"
Write-Host "============================================"
Write-Host ""
Write-Host "Setup complete."
