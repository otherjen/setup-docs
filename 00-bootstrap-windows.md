# Windows bootstrap — read this first if you're starting fresh

> **The chicken-and-egg fix.** The full Windows setup guide lives in this same
> folder at `09-windows-complete-setup.html` — but you can't read it from
> the clone before you've cloned the clone. This file is the minimal markdown
> subset of Phases 1–3 that bootstraps you to the point where you can open the
> full HTML guide locally. It renders natively on github.com, so you can read
> it on the fresh PC without installing anything yet.

**Three ways to read the full guide, ranked by portability:**

1. **The PDF (best — works anywhere, offline, no auth):**
   [`09-windows-complete-setup.pdf`](./09-windows-complete-setup.pdf) — full
   thailight-styled PDF, ~5MB. Click "Download raw file" in GitHub's UI, save
   to phone / USB stick / email attachment / Dropbox before going to the
   Windows PC. Self-contained, opens in any PDF viewer offline.

2. **The HTML (best after Phase 3):** once you've cloned the repo locally on
   Windows, open `$HOME\.claude\docs\migration-2026-04\09-windows-complete-setup.html`
   with `start ""` from PowerShell or by double-clicking in Explorer.

3. **The bookmark URL (this file — fine for Phases 1-3):**
   https://github.com/otherjen/claude-config/blob/main/docs/migration-2026-04/00-bootstrap-windows.md

Once Phase 3 below completes, you'll open the full HTML guide locally and
continue from Phase 4. The HTML version of Phases 1–3 has more context and
troubleshooting — only consult it if something goes wrong in this bootstrap.

---

## What you need before starting

- Windows 10 / 11
- Admin rights (for `winget` installs in Phase 1 + Task Scheduler later in the full guide)
- A working internet connection (~50 MB of installs)
- ~3 GB free disk
- Your GitHub account credentials (for `gh auth login`)

If the PC has an existing `%USERPROFILE%\.claude\` folder from a previous
Claude Code install — leave it alone, Phase 3 below moves it aside safely.

---

## Phase 1 — Install the tools

Open PowerShell **as administrator** (Win → PowerShell → right-click → Run as
administrator). First-wave installs need elevated privileges.

```powershell
winget install --id Git.Git -e
winget install --id GitHub.cli -e
winget install --id zricethezav.gitleaks -e
winget install --id OpenJS.NodeJS.LTS -e
```

Each install will prompt to accept terms — accept. If anything says "already
installed", skip and continue.

**Close the admin PowerShell** and open a **regular** PowerShell window (so the
new PATH entries are picked up).

```powershell
# Point npm's global installs to a user-writable directory.
# Sidesteps EPERM when winget installed Node "for all users" and npm tries to
# write into C:\Program Files\nodejs\node_modules\ from a non-admin shell.
if (-not (Test-Path "$HOME\AppData\Roaming\npm")) {
    New-Item -ItemType Directory -Path "$HOME\AppData\Roaming\npm" -Force | Out-Null
}
npm config set prefix "$HOME\AppData\Roaming\npm"

# Install Claude Code itself
npm install -g @anthropic-ai/claude-code
```

Verify everything is callable:

```powershell
git --version
gh --version
gitleaks version
node --version
claude --version
```

All six should return a version. If `claude --version` says "not recognized" —
close and reopen PowerShell. If it still doesn't, add `$HOME\AppData\Roaming\npm`
to your user PATH manually (Win → "Edit environment variables for your account").

---

## Phase 2 — Configure Git

```powershell
git config --global user.name "Jenny Heine"
git config --global user.email "thejenzen@gmail.com"
git config --global init.defaultBranch main
git config --global pull.rebase true

# Windows-specific knobs
git config --global core.autocrlf false      # rely on .gitattributes instead
git config --global core.longpaths true      # avoid the 260-char path wall
git config --global core.symlinks true       # honor symlinks (needs Developer Mode)
```

Authenticate with GitHub via browser flow:

```powershell
gh auth login
```

Answer the prompts:
- **GitHub.com** (not Enterprise)
- **HTTPS** (not SSH)
- **Y** (authenticate Git with GitHub credentials)
- **Login with a web browser** — press Enter, copy the 8-character code,
  paste it in the browser tab that opens, authorize.

Verify:

```powershell
gh auth status
```

Should say "Logged in to github.com" as the correct account.

---

## Phase 3 — Clone the config repo

If this PC already has a `%USERPROFILE%\.claude\` folder, move it aside (don't
delete — the backup lets you cherry-pick credentials later):

```powershell
if (Test-Path "$HOME\.claude") {
    Move-Item "$HOME\.claude" "$HOME\.claude.pre-migration-backup"
}
```

Clone the repo into `~/.claude`:

```powershell
gh repo clone claude-config "$HOME\.claude"
cd "$HOME\.claude"
```

Wire up the gitleaks pre-commit hook for this clone:

```powershell
git config --local core.hooksPath git-hooks
git config --local --get core.hooksPath   # should print: git-hooks
```

Confirm the clone is clean:

```powershell
git status        # should say: working tree clean
git remote -v     # should show: origin → github.com/otherjen/claude-config
```

If you had a pre-migration backup, restore credentials selectively (only the
auth file, NOT the transient state):

```powershell
$Backup = "$HOME\.claude.pre-migration-backup"
if (Test-Path "$Backup\.credentials.json") {
    Copy-Item "$Backup\.credentials.json" "$HOME\.claude\.credentials.json"
}
```

---

## ✅ Bootstrap complete — open the full guide

The full thailight-styled setup guide is now on this PC. Open it locally in
your default browser:

```powershell
start "" "$HOME\.claude\docs\migration-2026-04\09-windows-complete-setup.html"
```

Continue from **Phase 4 — Verify the agents**. Skip past or skim Phases 1–3
in the HTML — you already did them. The HTML versions have more verification
checks and troubleshooting context that may be useful if something feels off,
but the work itself is done.

---

## If something here went wrong

The full HTML guide's Phase 1–3 sections have the detailed troubleshooting:

- `winget` "package not found" → run `winget source update`, retry
- `npm install -g` fails with EPERM → the prefix step above handles this; re-verify
- `gh auth status` shows wrong account → run `gh auth logout` then `gh auth login` again
- `git status` shows surprising changes → check `git diff` before doing anything

If you're truly stuck, the bootstrap is recoverable — `Remove-Item $HOME\.claude -Recurse -Force` (only if no real work is there) and start over.
