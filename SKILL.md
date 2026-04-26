---
name: project-scaffolder
description: Use when the user asks to create a new Claude Code project, bootstrap a repo, or set up CLAUDE.md/docs/permissions on Windows. Wraps the `np` PowerShell scaffolder (this repo) — invoke `np <name>` instead of hand-writing boilerplate.
---

# project-scaffolder

This skill exposes the `np` PowerShell scaffolder shipped in this repository.
Use it any time the user wants a fresh Claude Code project on Windows.

## When to use

- "Create a new project called X"
- "Bootstrap a repo with CLAUDE.md and docs"
- "Set up permissions for a new project"
- "Scaffold a new directory with the agent guidance template"

## Prerequisites

- Windows + PowerShell 5.1 or 7.x
- Repo cloned to `~/Claude/.scaffold/` (or any stable location)
- `np` alias installed (one-time `& <repo>/Install-Alias.ps1`)
- Optional: global agent guidance at `~/.claude/CLAUDE.md`

If any prerequisite is missing, follow the README.

## How to invoke

```powershell
np <project-name>              # default: creates ~/Claude/<project-name>
np <name> -WithGit             # also runs git init
np <name> -DryRun              # preview only, no writes
np <name> -Force               # overwrite existing files
np <name> -Target <path>       # custom location
```

The scaffolder is **idempotent** — re-running on an existing project is safe
and skips files that already exist.

## What it produces

```
<name>/
├── CLAUDE.md                  # agent guidance from ~/.claude/CLAUDE.md
├── README.md
├── .gitignore
├── docs/{architecture,gotchas}.md
└── .claude/
    ├── settings.local.json    # broad allow, narrow deny
    └── .scaffold-version
```

## Auto-sync behavior

- **Pull-side**: `np` checks if `~/.claude/CLAUDE.md` is newer than the
  bundled template before scaffolding. Auto-syncs when stale. Always on.
- **Push-side** (optional): `Sync-OnHook.ps1` registered as PostToolUse
  hook re-syncs the moment the global file is edited. See README.

## Notes for the agent

- Always quote paths with spaces.
- The scaffolder writes UTF-8 **without** BOM for portability. The PS1 files
  themselves are UTF-8 **with** BOM (PS 5.1 requirement for Cyrillic).
- After scaffolding with `-WithGit`, no remote is added — leave that to the
  user or follow up with `gh repo create` if they ask.
- The default permissions (`templates/.claude/settings.local.json.tmpl`)
  cover most workflows; only edit per-project `settings.local.json` if the
  user has a specific reason.
