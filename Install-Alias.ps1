<#
.SYNOPSIS
  Устанавливает алиас `np` в профиль PowerShell.

.DESCRIPTION
  Идемпотентный — повторный запуск не дублирует блок.
  Создаёт профиль, если его нет.
#>

[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$marker = '# === Скаффолдер новых проектов (np) ==='
$endMarker = '# === /Скаффолдер ==='

$snippet = @"

$marker
function New-ClaudeProject {
    & "C:\Users\Sevr\Claude\.scaffold\New-Project.ps1" @args
}
Set-Alias np New-ClaudeProject
$endMarker
"@

$profileDir = Split-Path -Parent $PROFILE
if (-not (Test-Path $profileDir)) {
    New-Item -ItemType Directory -Path $profileDir -Force | Out-Null
    Write-Host "Создана папка профиля: $profileDir" -ForegroundColor Green
}

if (-not (Test-Path $PROFILE)) {
    [System.IO.File]::WriteAllText($PROFILE, '', [System.Text.UTF8Encoding]::new($true))
    Write-Host "Создан пустой профиль: $PROFILE" -ForegroundColor Green
}

$existing = Get-Content -Path $PROFILE -Raw -ErrorAction SilentlyContinue
if ($null -eq $existing) { $existing = '' }

if ($existing -match [regex]::Escape($marker)) {
    Write-Host "Алиас уже установлен в профиле — пропускаю." -ForegroundColor Yellow
} else {
    $newContent = $existing + $snippet + "`r`n"
    [System.IO.File]::WriteAllText($PROFILE, $newContent, [System.Text.UTF8Encoding]::new($true))
    Write-Host "Алиас np добавлен в: $PROFILE" -ForegroundColor Green
}

Write-Host ""
Write-Host "Закрой это окно PowerShell и открой новое."
Write-Host "После этого команда 'np myapp' будет работать из любой папки."
