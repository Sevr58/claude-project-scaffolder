<#
.SYNOPSIS
  Re-syncs templates\CLAUDE.md.tmpl from the global ~/.claude/CLAUDE.md.

.DESCRIPTION
  Run this whenever the global CLAUDE.md changes, so future `np` invocations
  use the up-to-date rules. Adds the project header (placeholders) on top of
  the global content.

  Bumps the scaffold version (PATCH) so projects can detect drift.
#>

[CmdletBinding()]
param(
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

$ScaffoldDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
$GlobalClaude  = Join-Path $env:USERPROFILE '.claude\CLAUDE.md'
$TemplateFile  = Join-Path $ScaffoldDir 'templates\CLAUDE.md.tmpl'
$VersionFile   = Join-Path $ScaffoldDir 'version.txt'

if (-not (Test-Path $GlobalClaude)) {
    Write-Error "Global CLAUDE.md not found at: $GlobalClaude"
}

$global = [System.IO.File]::ReadAllText($GlobalClaude, [System.Text.UTF8Encoding]::new($false))

# Project header that wraps the global content. Uses placeholders the
# scaffolder will substitute when copying into a new project.
$header = @"
# __PROJECT_NAME__

> Last updated: __DATE__
> Scaffold version: __SCAFFOLD_VERSION__

## About

_TBD: one or two lines about what this project is and why it exists._

## Stack

_TBD: language, framework, key libraries._

## Structure

See ``[docs/architecture.md](docs/architecture.md)``.

## Gotchas

See ``[docs/gotchas.md](docs/gotchas.md)`` — recorded pitfalls and how they were fixed.

---

# Agent Guidance (inherited from global)

> The rules below are copied from the user's global CLAUDE.md so this project
> stays self-contained even if moved to another machine. Project-specific
> overrides should go in a clearly marked section at the bottom.

---

"@

$footer = @"


---

## Project Overrides

> Add project-specific rules here. Anything in this section overrides the
> inherited rules above for this project only.

_None yet._

---

## Changelog

- **__DATE__** — initial scaffold from global template (version __SCAFFOLD_VERSION__).
"@

# Strip the leading "# Global Agent Guidance" + opening blockquote + the
# trailing "---" separator from the global file — we replace them with the
# project-specific header above (which already ends with its own "---").
$globalStripped = $global -replace '^#\s+Global Agent Guidance\s*\r?\n(>.*\r?\n)*\r?\n(---\s*\r?\n\r?\n)?', ''

$merged = $header + $globalStripped + $footer

if ($DryRun) {
    Write-Host "[dry-run] would write template ($($merged.Length) chars) to:" -ForegroundColor Cyan
    Write-Host "  $TemplateFile"
    Write-Host ""
    Write-Host "First 30 lines preview:" -ForegroundColor DarkGray
    ($merged -split "`n" | Select-Object -First 30) -join "`n" | Write-Host
    return
}

# Bump PATCH version automatically so the stamp in new projects reflects the change.
$currentVersion = (Get-Content $VersionFile -Raw).Trim()
$parts = $currentVersion -split '\.'
if ($parts.Length -eq 3) {
    $parts[2] = ([int]$parts[2] + 1).ToString()
    $newVersion = $parts -join '.'
} else {
    $newVersion = $currentVersion
}
[System.IO.File]::WriteAllText($VersionFile, "$newVersion`n", [System.Text.UTF8Encoding]::new($false))

# Write the template (UTF-8 without BOM — markdown doesn't need it).
[System.IO.File]::WriteAllText($TemplateFile, $merged, [System.Text.UTF8Encoding]::new($false))

Write-Host "Template synced." -ForegroundColor Green
Write-Host "  Source : $GlobalClaude"
Write-Host "  Target : $TemplateFile"
Write-Host "  Length : $($merged.Length) chars"
Write-Host "  Version: $currentVersion -> $newVersion"
