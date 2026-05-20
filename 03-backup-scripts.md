# Guide 03 — Set up daily CLAUDE.md backup scripts

**Goal:** Protect against accidental corruption of the global `CLAUDE.md` with a daily timestamped backup on both Mac and Windows, keeping the last 30 days.

**Prerequisites:** Guide 02 complete (global CLAUDE.md exists).

**Estimated time:** 20 minutes on Mac. Windows part is done later in Guide 05.

**Machine:** Mac now. Windows section included for reference — execute it AFTER Guide 05.

---

## Mac — `cron` + bash script

### 1. Create the backup script

```bash
mkdir -p ~/.claude/backups
cat > ~/.claude/backup-claude-md.sh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
SRC="$HOME/.claude/CLAUDE.md"
DEST_DIR="$HOME/.claude/backups"
STAMP="$(date +%Y-%m-%d)"
DEST="$DEST_DIR/CLAUDE.md.$STAMP.bak"

mkdir -p "$DEST_DIR"
[[ -f "$SRC" ]] || { echo "missing: $SRC" >&2; exit 1; }

# Skip if identical to most recent backup
LATEST="$(ls -1t "$DEST_DIR"/CLAUDE.md.*.bak 2>/dev/null | head -n1 || true)"
if [[ -n "$LATEST" ]] && cmp -s "$SRC" "$LATEST"; then
  exit 0
fi

cp -p "$SRC" "$DEST"

# Keep last 30, delete older
ls -1t "$DEST_DIR"/CLAUDE.md.*.bak | tail -n +31 | xargs -r rm -f
EOF

chmod +x ~/.claude/backup-claude-md.sh
```

### 2. Test it manually

```bash
~/.claude/backup-claude-md.sh
ls -la ~/.claude/backups/
```

Should show one `CLAUDE.md.YYYY-MM-DD.bak` file. Running it again immediately should NOT create a second file (cmp check).

### 3. Grant cron Full Disk Access (critical macOS gotcha)

System Settings → Privacy & Security → Full Disk Access → `+` → `Cmd+Shift+G` → type `/usr/sbin/cron` → Add.

Without this, cron silently fails to read files in `~/.claude/` on modern macOS.

### 4. Schedule daily at 3 AM

```bash
(crontab -l 2>/dev/null; echo "0 3 * * * /bin/bash -lc '\$HOME/.claude/backup-claude-md.sh' >> \$HOME/.claude/backup.log 2>&1") | crontab -
crontab -l
```

Should show the new line. If crontab was empty before, the `crontab -l` command before the pipe fails harmlessly (swallowed by `2>/dev/null`).

### 5. Add `backups/` and `backup.log` to future gitignore

Note for Guide 04: these entries must be in `.gitignore`:
```
backups/
backup.log
```
(Already planned — just a reminder.)

### 6. Verification

Wait until next 3 AM, or force-test by changing the cron line temporarily to run in 2 minutes:

```bash
# Test line: run once 2 minutes from now
# Use `date` to figure out the minute+2, then replace the line in crontab -e
# After it runs, check:
tail ~/.claude/backup.log
ls -la ~/.claude/backups/
```

Remember to restore `0 3 * * *` after testing.

---

## Windows — PowerShell + Task Scheduler

**Execute this AFTER Guide 05 clones the repo to Windows.**

### 1. Create the backup script

Save as `C:\Users\<you>\.claude\backup-claude-md.ps1`:

```powershell
$ErrorActionPreference = 'Stop'
$Src = Join-Path $HOME '.claude\CLAUDE.md'
$DestDir = Join-Path $HOME '.claude\backups'
$Stamp = Get-Date -Format 'yyyy-MM-dd'
$Dest = Join-Path $DestDir "CLAUDE.md.$Stamp.bak"

if (-not (Test-Path $Src)) { throw "Source missing: $Src" }
New-Item -ItemType Directory -Force -Path $DestDir | Out-Null

$latest = Get-ChildItem $DestDir -Filter 'CLAUDE.md.*.bak' -ErrorAction SilentlyContinue |
          Sort-Object LastWriteTime -Descending | Select-Object -First 1

if ($latest) {
    $h1 = (Get-FileHash $Src -Algorithm SHA256).Hash
    $h2 = (Get-FileHash $latest.FullName -Algorithm SHA256).Hash
    if ($h1 -eq $h2) { exit 0 }
}

Copy-Item $Src $Dest -Force

Get-ChildItem $DestDir -Filter 'CLAUDE.md.*.bak' |
    Sort-Object LastWriteTime -Descending |
    Select-Object -Skip 30 |
    Remove-Item -Force
```

### 2. Test it manually

```powershell
& "$HOME\.claude\backup-claude-md.ps1"
Get-ChildItem "$HOME\.claude\backups\"
```

### 3. Register the scheduled task (run in elevated PowerShell)

```powershell
$Action = New-ScheduledTaskAction -Execute 'powershell.exe' `
  -Argument '-NoProfile -ExecutionPolicy Bypass -File "%USERPROFILE%\.claude\backup-claude-md.ps1"'
$Trigger = New-ScheduledTaskTrigger -Daily -At 3:00am
$Settings = New-ScheduledTaskSettingsSet -StartWhenAvailable `
  -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Register-ScheduledTask -TaskName 'Backup-CLAUDE.md' `
  -Action $Action -Trigger $Trigger -Settings $Settings
```

`-StartWhenAvailable` is the critical flag — it catches up at next wake if the laptop slept through 3 AM.

### 4. Verification

```powershell
Get-ScheduledTask -TaskName 'Backup-CLAUDE.md'
# Right-click the task in Task Scheduler GUI → Run → then check:
Get-ChildItem "$HOME\.claude\backups\"
```

---

## Report back to phi

- Mac backup script created and tested (one `.bak` file exists)
- Cron job scheduled, `/usr/sbin/cron` has Full Disk Access
- Windows section noted for execution after Guide 05

## Rollback

**Mac:**
```bash
crontab -e   # delete the backup line
rm ~/.claude/backup-claude-md.sh
rm -rf ~/.claude/backups
```

**Windows:**
```powershell
Unregister-ScheduledTask -TaskName 'Backup-CLAUDE.md' -Confirm:$false
Remove-Item "$HOME\.claude\backup-claude-md.ps1"
Remove-Item "$HOME\.claude\backups" -Recurse -Force
```

---

**Next guide:** `04-github-setup.md` — create the private GitHub repo and push the Mac config.
