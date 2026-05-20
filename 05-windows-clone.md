# Guide 05 — Clone the config to the Windows machine

**Goal:** Get the Windows machine synced with the Mac via the `claude-config` repo, then execute the Windows portion of Guide 03 (backup script).

**Prerequisites:** Guide 04 complete. Repo exists on GitHub with Mac config pushed.

**Estimated time:** 30 minutes.

**Machine:** Windows.

---

## 0. Pre-flight safety on Windows

Back up any existing `~/.claude/`:

```powershell
if (Test-Path "$HOME\.claude") {
    Move-Item "$HOME\.claude" "$HOME\.claude.pre-migration-backup"
}
Get-ChildItem $HOME -Force -Filter '.claude*'
```

---

## 1. Install prerequisites

Open PowerShell as administrator (for `winget`):

```powershell
winget install --id Git.Git -e
winget install --id GitHub.cli -e
```

Close and reopen PowerShell (non-admin from here on) so PATH updates take effect.

```powershell
git --version
gh --version
```

---

## 2. One-time git config (Windows-specific settings)

```powershell
git config --global user.name "Jenny Heine"
git config --global user.email "thejenzen@gmail.com"
git config --global init.defaultBranch main
git config --global pull.rebase true
git config --global core.autocrlf false       # rely on .gitattributes instead
git config --global core.longpaths true       # avoid 260-char path pain
```

Verify:
```powershell
git config --global --list
```

---

## 3. Authenticate with GitHub

```powershell
gh auth login
```

Same answers as Mac: GitHub.com → HTTPS → Y → web browser.

```powershell
gh auth status
```

---

## 4. Clone the repo into `~/.claude/`

```powershell
gh repo clone claude-config "$HOME\.claude"
cd "$HOME\.claude"
Get-ChildItem -Force
```

Should see `CLAUDE.md`, `agents/`, `memory/`, `.gitignore`, `.gitattributes`, `.git/`, etc.

---

## 5. Restore machine-specific files from the backup

The repo excludes credentials, sessions, projects, etc. If the Windows machine had existing Claude Code state you want to preserve (auth, current session context), copy selectively from the backup:

```powershell
$Backup = "$HOME\.claude.pre-migration-backup"

# Credentials — only if you want to reuse existing auth (otherwise Claude Code will prompt on next launch)
if (Test-Path "$Backup\.credentials.json") {
    Copy-Item "$Backup\.credentials.json" "$HOME\.claude\.credentials.json"
}

# MCP/project trust state
if (Test-Path "$HOME\.claude.json") {
    Write-Host "Existing ~/.claude.json preserved (not inside repo folder)"
}
```

Do NOT copy `projects/`, `sessions/`, `todos/`, `statsig/`, or `shell-snapshots/` from the backup — they're machine-specific transient state that the local Claude Code will regenerate.

---

## 6. Verify line endings are correct

Open `$HOME\.claude\CLAUDE.md` in VS Code or Notepad++.

Bottom-right status bar should show **LF** (not CRLF) — because `.gitattributes` forces `eol=lf` for `*.md`.

Open `$HOME\.claude\backup-claude-md.ps1` (doesn't exist yet — will be created in next step). When it does, its line endings should be **CRLF**.

---

## 7. Execute the Windows part of Guide 03 now

Go back to Guide 03 and run the Windows section:
1. Create `backup-claude-md.ps1`
2. Test manually
3. Register the scheduled task (elevated PowerShell)
4. Verify

Since `.gitignore` already contains `backups/` and `backup.log`, these won't be committed.

**Important:** commit the `backup-claude-md.ps1` script itself (it's useful on both machines):

```powershell
cd "$HOME\.claude"
git add backup-claude-md.ps1
git commit -m "add windows backup script"
git push
```

Then on the **Mac**, pull it down:
```bash
cd ~/.claude
git pull
ls backup-claude-md.ps1   # now exists on Mac too (harmless; never executes)
```

---

## 8. Smoke test end-to-end sync

**On Windows:**
```powershell
cd "$HOME\.claude"
Add-Content CLAUDE.md "`n<!-- windows sync test -->"
git add CLAUDE.md
git commit -m "test: windows sync"
git push
```

**On Mac:**
```bash
cd ~/.claude
git pull
grep "windows sync test" CLAUDE.md
```

Should find the line. Then remove it:
```bash
# Edit the file to remove the test line
git add CLAUDE.md
git commit -m "cleanup: remove sync test"
git push
```

**Back on Windows:**
```powershell
cd "$HOME\.claude"
git pull
Select-String "windows sync test" CLAUDE.md
```

Should return nothing — the cleanup synced down.

---

## 9. Test Claude Code on Windows

Launch Claude Code from any terminal. Run:

```
/agents
```

All 8 agents should appear. Test a trigger phrase that worked on Mac — should behave identically.

Run:
```
/memory
```

Should open the global CLAUDE.md with imports expanded.

---

## 10. Report back to phi

- Windows machine cloned successfully
- All 8 agents present and routing
- Global memory loads with imports
- Backup script scheduled and tested
- Two-way sync verified (Mac → Windows AND Windows → Mac)
- Any paths/line-ending issues encountered and how they were resolved

---

## Known Windows gotchas

- **Symlinks:** If any Claude Code feature creates symlinks inside `~/.claude/`, Windows needs Developer Mode enabled (Settings → Privacy & security → For developers → Developer Mode → On) and `git config --global core.symlinks true`.
- **Path length:** `core.longpaths true` (set in Step 2) handles most cases. If you ever see "filename too long" errors, that's the fix.
- **OneDrive:** If `C:\Users\<you>\` is OneDrive-synced, `.claude\` may be backed up to OneDrive too. This doesn't break anything (git repo still works), but creates a redundant backup. Exclude via OneDrive settings if it bothers you: OneDrive → Settings → Account → Choose folders → uncheck `.claude`.
- **Execution Policy:** If PowerShell refuses to run the backup script, the scheduled task uses `-ExecutionPolicy Bypass` which sidesteps this. For manual runs: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.

---

## Rollback

```powershell
Remove-Item "$HOME\.claude" -Recurse -Force
if (Test-Path "$HOME\.claude.pre-migration-backup") {
    Move-Item "$HOME\.claude.pre-migration-backup" "$HOME\.claude"
}
```

---

**Next guide:** `06-drive-deprecation.md` — stop using Google Drive for config sync, archive the old folders.
