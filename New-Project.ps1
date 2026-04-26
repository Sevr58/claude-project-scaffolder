<#
.SYNOPSIS
  Скаффолдер новых проектов: копирует шаблоны в целевую папку.

.DESCRIPTION
  Идемпотентный — пропускает существующие файлы, если не указан -Force.
  Подставляет плейсхолдеры __DATE__, __PROJECT_NAME__, __SCAFFOLD_VERSION__.
  Стампит .claude/.scaffold-version для отслеживания версии скаффолда.

.PARAMETER Name
  Имя проекта (используется в плейсхолдерах и как имя папки, если -Target не задан).

.PARAMETER Target
  Куда скаффолдить. По умолчанию: C:\Users\Sevr\Claude\<Name>.

.PARAMETER Force
  Перезаписать существующие файлы. ОПАСНО — затрёт твои правки.

.PARAMETER DryRun
  Показать, что было бы создано, но ничего не писать.

.PARAMETER WithGit
  После скаффолда сделать git init в целевой папке.

.EXAMPLE
  .\New-Project.ps1 myapp
  .\New-Project.ps1 myapp -WithGit
  .\New-Project.ps1 myapp -DryRun
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Name,

    [string]$Target,

    [switch]$Force,

    [switch]$DryRun,

    [switch]$WithGit
)

$ErrorActionPreference = 'Stop'

$ScaffoldDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
$TemplatesDir  = Join-Path $ScaffoldDir 'templates'
$VersionFile   = Join-Path $ScaffoldDir 'version.txt'

if (-not (Test-Path $TemplatesDir)) {
    Write-Error "Не найдена папка шаблонов: $TemplatesDir"
}
if (-not (Test-Path $VersionFile)) {
    Write-Error "Не найден файл версии: $VersionFile"
}

# Auto-sync шаблона CLAUDE.md, если глобальный новее. Без этого новый проект
# может получить устаревший CLAUDE.md, если глобальный был обновлён вручную
# или агентом по правилам Self-Improvement.
$globalClaude = Join-Path $env:USERPROFILE '.claude\CLAUDE.md'
$claudeTemplate = Join-Path $TemplatesDir 'CLAUDE.md.tmpl'
$syncScript = Join-Path $ScaffoldDir 'Sync-Template.ps1'
if ((Test-Path $globalClaude) -and (Test-Path $syncScript)) {
    $needSync = $true
    if (Test-Path $claudeTemplate) {
        $globalMtime = (Get-Item $globalClaude).LastWriteTime
        $tmplMtime = (Get-Item $claudeTemplate).LastWriteTime
        $needSync = $globalMtime -gt $tmplMtime
    }
    if ($needSync -and -not $DryRun) {
        Write-Host "  sync       глобальный CLAUDE.md новее шаблона — пересинхронизирую" -ForegroundColor Cyan
        & $syncScript | Out-Null
    }
}

$ScaffoldVersion = (Get-Content $VersionFile -Raw).Trim()
$Today = Get-Date -Format 'yyyy-MM-dd'

if (-not $Target) {
    $Target = Join-Path 'C:\Users\Sevr\Claude' $Name
}
$Target = [System.IO.Path]::GetFullPath($Target)

if (-not (Test-Path $Target)) {
    if ($DryRun) {
        Write-Host "  [dry-run] создал бы папку: $Target" -ForegroundColor Cyan
    } else {
        New-Item -ItemType Directory -Path $Target -Force | Out-Null
    }
}

Write-Host ""
Write-Host "Цель:        $Target" -ForegroundColor DarkGray
Write-Host "Имя проекта: $Name" -ForegroundColor DarkGray
Write-Host "Версия:      $ScaffoldVersion" -ForegroundColor DarkGray
Write-Host "Дата:        $Today" -ForegroundColor DarkGray
if ($DryRun) { Write-Host "(dry-run — ничего не пишется)" -ForegroundColor Cyan }
if ($Force)  { Write-Host "(force — существующие файлы будут перезаписаны)" -ForegroundColor Yellow }
Write-Host ""

$created = 0; $skipped = 0; $overwritten = 0

# Подстановка плейсхолдеров в строке.
function Expand-Placeholders {
    param([string]$Text)
    return $Text `
        -replace '__DATE__', $Today `
        -replace '__SCAFFOLD_VERSION__', $ScaffoldVersion `
        -replace '__PROJECT_NAME__', $Name
}

# Копирует один шаблон в целевую папку.
function Copy-Template {
    param(
        [string]$SourceFile,    # полный путь к .tmpl
        [string]$RelativeOut    # относительный путь без .tmpl
    )

    $dest = Join-Path $Target $RelativeOut
    $existed = Test-Path $dest

    if ($existed -and -not $Force) {
        Write-Host "  skip       $RelativeOut (уже есть)" -ForegroundColor Yellow
        $script:skipped++
        return
    }

    if ($DryRun) {
        if ($existed) {
            Write-Host "  would overwrite $RelativeOut" -ForegroundColor Yellow
        } else {
            Write-Host "  would create    $RelativeOut" -ForegroundColor Green
        }
        return
    }

    $destDir = Split-Path -Parent $dest
    if (-not (Test-Path $destDir)) {
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null
    }

    $content = Get-Content -Path $SourceFile -Raw -Encoding UTF8
    $expanded = Expand-Placeholders -Text $content
    # Записываем UTF-8 без BOM — важно для совместимости (Set-Content в 5.1
    # по умолчанию пишет UTF-16 LE с BOM, что ломает парсеры).
    [System.IO.File]::WriteAllText($dest, $expanded, [System.Text.UTF8Encoding]::new($false))

    if ($existed) {
        Write-Host "  overwrite  $RelativeOut" -ForegroundColor Yellow
        $script:overwritten++
    } else {
        Write-Host "  create     $RelativeOut" -ForegroundColor Green
        $script:created++
    }
}

# Обходим все .tmpl-файлы и копируем по их относительному пути.
$templates = Get-ChildItem -Path $TemplatesDir -File -Recurse -Filter '*.tmpl' | Sort-Object FullName
foreach ($tmpl in $templates) {
    $rel = $tmpl.FullName.Substring($TemplatesDir.Length + 1)
    $out = $rel -replace '\.tmpl$', ''
    Copy-Template -SourceFile $tmpl.FullName -RelativeOut $out
}

# Стамп версии скаффолда — позволяет в будущем понять, на какой версии собрано.
if (-not $DryRun) {
    $marker = Join-Path $Target '.claude\.scaffold-version'
    $markerDir = Split-Path -Parent $marker
    if (-not (Test-Path $markerDir)) {
        New-Item -ItemType Directory -Path $markerDir -Force | Out-Null
    }
    $markerContent = @"
# Создано скаффолдером New-Project.ps1. Не править вручную.
version: $ScaffoldVersion
project: $Name
scaffolded: $Today
"@
    [System.IO.File]::WriteAllText($marker, $markerContent, [System.Text.UTF8Encoding]::new($false))
    Write-Host "  stamp      .claude\.scaffold-version" -ForegroundColor Cyan
}

# Опциональный git init.
if ($WithGit -and -not $DryRun) {
    Push-Location $Target
    try {
        if (Test-Path '.git') {
            Write-Host "  git        уже инициализирован, пропускаю" -ForegroundColor Yellow
        } else {
            git init --quiet
            Write-Host "  git        init выполнен" -ForegroundColor Green
        }
    } finally {
        Pop-Location
    }
}

Write-Host ""
Write-Host ('-' * 50) -ForegroundColor DarkGray
Write-Host ("Создано: {0}   Перезаписано: {1}   Пропущено: {2}" -f $created, $overwritten, $skipped)
Write-Host "Папка: $Target"
if ($skipped -gt 0 -and -not $Force) {
    Write-Host "(пропущенные файлы уже существовали; -Force чтобы перезаписать)" -ForegroundColor DarkGray
}
