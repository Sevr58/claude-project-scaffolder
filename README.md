# claude-project-scaffolder

A PowerShell scaffolder that creates new Claude Code projects with the right
files in the right places — `CLAUDE.md`, `docs/`, broad-but-safe permissions,
and a synced agent guidance template — in a single command.

> Built for Windows + PowerShell 5.1 / 7.x.

---

## What you get

After `np myapp`:

```
myapp/
├── CLAUDE.md                       # agent guidance (English, inherited from global)
├── README.md                       # project README scaffold
├── .gitignore
├── docs/
│   ├── architecture.md
│   └── gotchas.md
└── .claude/
    ├── settings.local.json         # broad permissions, narrow deny list
    └── .scaffold-version           # version stamp
```

`CLAUDE.md` is built from a single source of truth at `~/.claude/CLAUDE.md`
and stays in sync automatically (see [Auto-sync](#auto-sync)).

---

## Install

1. Clone this repo somewhere stable (e.g. `C:\Users\<you>\Claude\.scaffold`):

   ```powershell
   git clone https://github.com/Sevr58/claude-project-scaffolder.git $env:USERPROFILE\Claude\.scaffold
   ```

2. Allow local script execution (one-time):

   ```powershell
   Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
   ```

3. Install the `np` alias into your PowerShell profile:

   ```powershell
   & $env:USERPROFILE\Claude\.scaffold\Install-Alias.ps1
   ```

   Restart your shell (or `. $PROFILE`) and you're done.

4. (Optional) Place your global agent rules at `~/.claude/CLAUDE.md`. The
   scaffolder will pull from this file. If it doesn't exist, the bundled
   template is used as-is.

5. (Optional) Wire the auto-sync hook — see [Auto-sync](#auto-sync) below.

---

## Usage

```powershell
np myapp                       # create C:\Users\<you>\Claude\myapp
np myapp -WithGit              # also `git init`
np myapp -DryRun               # show what would be created
np myapp -Force                # overwrite existing files
np myapp -Target D:\dev\myapp  # custom target directory
```

The scaffolder is **idempotent**: running `np myapp` twice skips files that
already exist (unless you pass `-Force`).

---

## Permissions model

`.claude/settings.local.json` ships with broad allow rules so the agent rarely
asks for confirmation, paired with a focused deny list for genuinely risky
operations.

**Allowed without prompt** (excerpt):

- All `Read`, `Glob`, `Grep`, `Edit`, `Write`, `WebFetch`, `WebSearch`
- Bash: `ls`, `cat`, `git:*`, `gh:*`, `npm:*`, `pnpm:*`, `yarn:*`, `python:*`,
  `pip:*`, `pytest:*`, `cargo:*`, `go:*`, `docker:*`, `make:*`, `curl:*`,
  `powershell:*`
- All `PowerShell`

**Denied** (excerpt):

- `rm -rf` against system roots, `sudo`, `shutdown`, `format`
- `git push --force` to `origin/main` or `origin/master`
- `Read(**/.env)`, `Read(**/*.pem)`, `Read(**/id_rsa*)`
- `Edit(.env)`, `Write(.env)`
- `npm publish`, `cargo publish`, `twine upload`

Edit `templates/.claude/settings.local.json.tmpl` to taste — your changes will
ship in every future scaffold.

---

## Auto-sync

The agent guidance in `CLAUDE.md` evolves over time (see the
[Self-Improvement](templates/CLAUDE.md.tmpl) section in the template). To keep
new projects fresh:

### Pull-side sync (always on)

`New-Project.ps1` checks the mtime of `~/.claude/CLAUDE.md` against the bundled
template before scaffolding. If the global file is newer, it auto-syncs first.
**No setup needed** — this just works.

### Push-side sync (optional, requires hook)

To re-sync the template the **moment** you edit `~/.claude/CLAUDE.md`, register
this PostToolUse hook in `~/.claude/settings.json`:

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit|Write|MultiEdit",
        "hooks": [
          {
            "type": "command",
            "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"C:\\Users\\<you>\\Claude\\.scaffold\\Sync-OnHook.ps1\"",
            "async": true,
            "timeout": 30
          }
        ]
      }
    ]
  }
}
```

`Sync-OnHook.ps1` only fires the sync when the edited file is the global
`CLAUDE.md` — every other Edit/Write is a no-op.

---

## File layout

| File | Purpose |
|------|---------|
| `New-Project.ps1` | Main scaffolder. Idempotent, supports dry-run. |
| `Sync-Template.ps1` | Re-syncs `templates/CLAUDE.md.tmpl` from `~/.claude/CLAUDE.md`. Bumps PATCH version. |
| `Sync-OnHook.ps1` | PostToolUse wrapper around `Sync-Template.ps1`. |
| `Install-Alias.ps1` | Adds the `np` alias to your `$PROFILE`. |
| `version.txt` | SemVer of the scaffold. Stamped into every project's `.claude/.scaffold-version`. |
| `templates/` | Source-of-truth files copied (with placeholder substitution) into new projects. |

---

## Placeholders

Templates support these substitutions:

- `__PROJECT_NAME__` — name passed to `np`
- `__DATE__` — ISO date at scaffold time
- `__SCAFFOLD_VERSION__` — current SemVer from `version.txt`

---

## Why this exists

Manual `mkdir`, hand-writing `CLAUDE.md`, copying permission rules between
projects, forgetting the `docs/` skeleton — every new repo started with the
same boilerplate friction. This collapses it into `np myapp` and keeps the
agent guidance synced across every project automatically.

---

## License

MIT. See [LICENSE](LICENSE).
