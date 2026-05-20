# Guide 06 — Retire Google Drive as config sync

**Goal:** Confirm everything works from git, archive the old Drive-based folders, remove scattered sources of truth.

**Prerequisites:** Guides 01–05 complete. Both machines syncing via GitHub for at least 24 hours without issues.

**Estimated time:** 15 minutes active work + 30-day waiting period before final deletion.

**Machine:** Mac (source of the Drive folders).

---

## 1. Confirm the new setup is solid before touching Drive

**Mac:**
```bash
cd ~/.claude
git status                          # clean
ls agents/ | wc -l                  # 8
ls memory/ 2>/dev/null
head -5 CLAUDE.md
ls backups/ | wc -l                 # at least 1
```

**Windows:**
```powershell
cd "$HOME\.claude"
git status
(Get-ChildItem agents\).Count       # 8
Get-Content CLAUDE.md -First 5
(Get-ChildItem backups\).Count
```

Two-way sync smoke test:
- Add timestamped comment to `CLAUDE.md` on Mac → push → pull on Windows → confirm arrival
- Reverse direction
- Clean up the test comments

If anything is shaky, STOP. Do not archive until sync is rock solid.

---

## 2. Archive the Drive `.claude` folder

Rename in place (don't move, don't delete):

```bash
DRIVE="$HOME/Library/CloudStorage/GoogleDrive-thejenzen@gmail.com/My Drive"
mv "$DRIVE/.claude" "$DRIVE/.claude.ARCHIVED-$(date +%Y-%m-%d)"
ls "$DRIVE" | grep -i claude
```

Any broken symlink from `~/.claude/` into this folder now reveals itself — which is what we want.

---

## 3. Archive `private-agents/`

```bash
mv "$DRIVE/private-agents" "$DRIVE/private-agents.ARCHIVED-$(date +%Y-%m-%d)"
```

---

## 4. Hunt for and break remaining symlinks

```bash
find ~/.claude -type l -exec ls -la {} \;
ls -la ~ | grep -E '^l'
```

If `~/.claude` itself is a symlink pointing into Drive:

```bash
readlink ~/.claude                  # confirm target
rm ~/.claude                        # removes symlink, NOT the target
gh repo clone claude-config ~/.claude
```

For any other broken symlink inside `~/.claude/`, delete it:

```bash
# rm ~/.claude/<broken-symlink-name>
```

Also check `~/.claude.json` — if it's a symlink into Drive, replace with a real file (either copy from the archived Drive folder, or let Claude Code regenerate on next launch).

---

## 5. Update scripts/docs that referenced old paths

```bash
grep -r "GoogleDrive-thejenzen" ~/.claude/ 2>/dev/null
grep -r "private-agents" ~/.claude/ 2>/dev/null
grep -r "/My Drive/\.claude" ~/.claude/ 2>/dev/null
```

Any hits: update to new `~/.claude/` paths or delete if obsolete. Commit and push fixes.

The PowerShell launcher script (from phi's context) likely has Drive paths baked in. Find it (probably on Windows at `~/Documents/` or similar), update paths, and decide:
- If it belongs in the repo → commit to `~/.claude/` (e.g., as `~/.claude/scripts/launcher.ps1`)
- If machine-specific → leave local, document the update in phi's report

---

## 6. Pause Drive sync for archived folders

Google Drive app → Settings → Preferences → `My Drive` → selective sync / "Mirror files" config:
- Uncheck `.claude.ARCHIVED-*`
- Uncheck `private-agents.ARCHIVED-*`

This prevents re-sync if you ever touch them accidentally. Doesn't delete from Drive web — just stops local sync.

---

## 7. Verification

```bash
# Confirm ~/.claude is a real directory, not symlink
ls -la ~ | grep '.claude'           # should NOT show 'l' in permissions

# Confirm no broken symlinks remain
find ~/.claude -type l

# Confirm Claude Code still works end-to-end
# Launch Claude Code, run /agents and /memory — both should work normally
```

---

## 8. Set 30-day cleanup reminder

Create a ClickUp task or calendar entry for 30 days out:

```
Subject: Final cleanup — delete Claude migration archives

Tasks:
- rm -rf ~/.claude.pre-migration-backup
- rm -rf ~/migration-source
- Delete ~/My Drive/.claude.ARCHIVED-<date> from Google Drive (web UI → Trash)
- Delete ~/My Drive/private-agents.ARCHIVED-<date> from Google Drive
- Check git log to confirm nothing odd has been committed in the meantime
```

Do NOT delete earlier. The 30-day buffer catches "oh wait, I forgot about that one thing" moments.

---

## 9. Report back to phi

- Archived folder names (with dates)
- Any broken symlinks found and removed
- Any script path updates committed
- Drive sync paused for archives confirmed
- Both machines still operating normally from the git repo
- 30-day cleanup reminder set

---

## Rollback

If anything breaks, the archive is a rename — reverse it:

```bash
DRIVE="$HOME/Library/CloudStorage/GoogleDrive-thejenzen@gmail.com/My Drive"
mv "$DRIVE/.claude.ARCHIVED-<date>" "$DRIVE/.claude"
mv "$DRIVE/private-agents.ARCHIVED-<date>" "$DRIVE/private-agents"
```

Nothing is lost — just renamed.

---

**Next guide:** `07-project-structure.md` — set up the three project root folders.
