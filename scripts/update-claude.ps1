# Claude Code Auto-Updater — Windows Update Script
# Refs: SPEC-002

param(
    [string]$ConfigPath,
    [switch]$DryRun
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

$config = @{}
Get-Content $ConfigPath | ForEach-Object {
    $line = $_.Trim()
    if ($line -and -not $line.StartsWith("#")) {
        if ($line -match '^([A-Z_]+)=(.*)$') {
            $key = $Matches[1]
            $value = $Matches[2].Trim('"').Trim("'")
            $value = $value -replace '\$HOME', $env:USERPROFILE
            $config[$key] = $value
        }
    }
}

$ServiceName = if ($config["SERVICE_NAME"]) { $config["SERVICE_NAME"] } else { "claude-code-always-on" }
$LogRetentionDays = if ($config["LOG_RETENTION_DAYS"]) { [int]$config["LOG_RETENTION_DAYS"] } else { 30 }
$PinVersion = $config["PIN_VERSION"]
$MaxVersion = $config["MAX_VERSION"]
$PreUpdateHook = $config["PRE_UPDATE_HOOK"]
$PostUpdateHook = $config["POST_UPDATE_HOOK"]

# ─── Log setup ──────────────────────────────────────────
$LogDir = Join-Path $env:LOCALAPPDATA "claude-code\logs"
if (-not (Test-Path $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }
$LogFile = Join-Path $LogDir "updater.log"

function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $line = "[$timestamp] $Message"
    Add-Content -Path $LogFile -Value $line
    Write-Host $line
}

# ─── Log rotation (runs FIRST) ──────────────────────────
if ($LogRetentionDays -gt 0) {
    $cutoff = (Get-Date).AddDays(-$LogRetentionDays)
    Get-ChildItem -Path $LogDir -Filter "*.log" -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -lt $cutoff } |
        Remove-Item -Force -ErrorAction SilentlyContinue
}

# ─── Find claude ────────────────────────────────────────
$ClaudeBin = $null
$claudeCmd = Get-Command claude -ErrorAction SilentlyContinue
if ($claudeCmd) {
    $ClaudeBin = $claudeCmd.Source
} else {
    $savedPath = Join-Path $LogDir "claude-path"
    if (Test-Path $savedPath) {
        $ClaudeBin = (Get-Content $savedPath -Raw).Trim()
        if (-not (Test-Path $ClaudeBin)) { $ClaudeBin = $null }
    }
}

if (-not $ClaudeBin) {
    Write-Log "ERROR: claude not found in PATH or saved path"
    exit 1
}

# ─── Version helpers ────────────────────────────────────
function Get-ClaudeVersion {
    $output = & $ClaudeBin --version 2>&1 | Out-String
    if ($output -match '(\d+\.\d+\.\d+)') {
        return $Matches[1]
    }
    return $null
}

function Compare-Versions {
    param([string]$V1, [string]$V2)
    # Returns: 1 if V1 > V2, -1 if V1 < V2, 0 if equal
    $a = [System.Version]$V1
    $b = [System.Version]$V2
    return $a.CompareTo($b)
}

# ─── Run hook ──────────────────────────────────────────
function Invoke-Hook {
    param([string]$HookPath, [string]$HookName)
    if ($HookPath -and (Test-Path $HookPath)) {
        Write-Log "Running $HookName hook: $HookPath"
        try {
            & $HookPath
        } catch {
            Write-Log "WARN: $HookName hook failed: $_"
        }
    }
}

# ─── npm view with retry ───────────────────────────────
function Get-LatestVersion {
    $attempt = 0
    while ($attempt -lt 2) {
        try {
            $version = (npm view @anthropic-ai/claude-code version 2>&1).Trim()
            if ($version -match '^\d+\.\d+\.\d+$') {
                return $version
            }
        } catch {}
        $attempt++
        if ($attempt -lt 2) {
            Write-Log "WARN: npm view failed, retrying (attempt $($attempt + 1)/2)..."
            Start-Sleep -Seconds 3
        }
    }
    return $null
}

# ─── Main logic ────────────────────────────────────────
$currentVersion = Get-ClaudeVersion
if (-not $currentVersion) {
    Write-Log "ERROR: Could not determine current claude version"
    exit 1
}

$targetVersion = $null

if ($PinVersion) {
    # PIN_VERSION takes priority
    if ($currentVersion -eq $PinVersion) {
        if ($DryRun) {
            Write-Host "Already at pinned version $PinVersion"
            exit 0
        }
        Write-Log "No update needed: $currentVersion (pinned to $PinVersion)"
        exit 0
    }
    $targetVersion = $PinVersion
} else {
    $latestVersion = Get-LatestVersion
    if (-not $latestVersion) {
        Write-Log "ERROR: Failed to query npm registry after 2 attempts"
        exit 1
    }

    if ($currentVersion -eq $latestVersion) {
        if ($DryRun) {
            Write-Host "Already up to date: $currentVersion"
            exit 0
        }
        Write-Log "No update needed: $currentVersion is current"
        exit 0
    }

    # Check MAX_VERSION
    if ($MaxVersion) {
        if ((Compare-Versions $latestVersion $MaxVersion) -gt 0) {
            if ($DryRun) {
                Write-Host "New version $latestVersion available but exceeds MAX_VERSION $MaxVersion (current: $currentVersion)"
                exit 0
            }
            Write-Log "Skipped: version $latestVersion exceeds MAX_VERSION $MaxVersion"
            exit 0
        }
    }

    $targetVersion = $latestVersion
}

# ─── Dry-run ───────────────────────────────────────────
if ($DryRun) {
    Write-Host "New version $targetVersion available (current: $currentVersion)"
    exit 0
}

# ─── Install update ────────────────────────────────────
Invoke-Hook $PreUpdateHook "pre-update"

Write-Log "Updating: $currentVersion -> $targetVersion"

try {
    $output = npm install -g "@anthropic-ai/claude-code@$targetVersion" 2>&1 | Out-String
} catch {
    Write-Log "ERROR: npm install failed for version $targetVersion"
    if ($PinVersion) {
        Write-Log "ERROR: Pinned version $PinVersion may not exist"
    }
    Invoke-Hook $PostUpdateHook "post-update"
    exit 1
}

$newVersion = Get-ClaudeVersion
if ($newVersion -ne $targetVersion) {
    Write-Log "WARN: Expected $targetVersion but got $newVersion after install"
}

# ─── Restart watchdog via sentinel ─────────────────────
$sentinelFile = Join-Path $LogDir ".stop-watchdog"
New-Item -ItemType File -Path $sentinelFile -Force | Out-Null
Write-Log "Updated: $currentVersion -> $newVersion, watchdog restart triggered"

# Wait for watchdog to stop, then restart the task
Start-Sleep -Seconds 8
$watchdogTaskName = "$ServiceName-watchdog"
$task = Get-ScheduledTask -TaskName $watchdogTaskName -ErrorAction SilentlyContinue
if ($task) {
    if ($task.State -eq "Running") {
        Stop-ScheduledTask -TaskName $watchdogTaskName -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 2
    }
    Start-ScheduledTask -TaskName $watchdogTaskName
}

# Clean sentinel if still there
Remove-Item $sentinelFile -Force -ErrorAction SilentlyContinue

Invoke-Hook $PostUpdateHook "post-update"
