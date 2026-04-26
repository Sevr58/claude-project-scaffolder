<#
.SYNOPSIS
  Hook-обёртка: запускает Sync-Template, если был отредактирован глобальный CLAUDE.md.

.DESCRIPTION
  Регистрируется как PostToolUse hook в ~/.claude/settings.json для матчера
  Edit|Write|MultiEdit. Получает JSON через stdin, парсит tool_input.file_path,
  и если это путь к ~/.claude/CLAUDE.md — запускает Sync-Template.ps1.

  Должен быть быстрым — выполняется на каждый Edit/Write.
#>

$ErrorActionPreference = 'Stop'

$ScaffoldDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$SyncScript  = Join-Path $ScaffoldDir 'Sync-Template.ps1'
$GlobalClaude = Join-Path $env:USERPROFILE '.claude\CLAUDE.md'

# Прочитать stdin целиком.
$stdin = [Console]::In.ReadToEnd()
if ([string]::IsNullOrWhiteSpace($stdin)) { exit 0 }

try {
    $payload = $stdin | ConvertFrom-Json -ErrorAction Stop
} catch {
    exit 0
}

$filePath = $null
if ($payload.tool_input -and $payload.tool_input.file_path) {
    $filePath = [string]$payload.tool_input.file_path
}
if (-not $filePath) { exit 0 }

# Нормализовать путь и сравнить.
try {
    $editedFull = [System.IO.Path]::GetFullPath($filePath)
    $globalFull = [System.IO.Path]::GetFullPath($GlobalClaude)
} catch {
    exit 0
}

if ($editedFull -ieq $globalFull) {
    if (Test-Path $SyncScript) {
        try {
            & $SyncScript | Out-Null
        } catch {
            # Не валим инструмент из-за ошибки синка — просто молчим.
        }
    }
}

exit 0
