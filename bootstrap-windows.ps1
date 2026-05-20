# bootstrap-windows.ps1
#
# Single-command Windows bootstrap for phi's multi-agent Claude system.
# Handles Phases 1-3 of docs/migration-2026-04/09-windows-complete-setup.html —
# the parts that have to happen BEFORE Claude Code exists on Windows (and
# therefore can't be agent-driven). Phases 4+ are agent-driven via the prompt
# the script prints at the end.
#
# Usage (in an ADMIN PowerShell — Win → PowerShell → right-click → Run as administrator):
#
#   iwr -useb https://otherjen.github.io/setup-docs/bootstrap-windows.ps1 | iex
#
# Or save and execute:
#
#   irm https://otherjen.github.io/setup-docs/bootstrap-windows.ps1 -OutFile bootstrap.ps1
#   Set-ExecutionPolicy -Scope Process Bypass -Force
#   .\bootstrap.ps1
#
# Pauses at gh auth login (interactive browser flow). Tells you when to switch
# to a non-admin PowerShell. Hands off to Claude Code at the end with the
# exact agent prompt to paste.

$ErrorActionPreference = 'Stop'

function Write-Step([string]$msg) {
    Write-Host ""
    Write-Host "==> $msg" -ForegroundColor Cyan
}
function Write-Done([string]$msg) {
    Write-Host "    [done] $msg" -ForegroundColor Green
}
function Write-Note([string]$msg) {
    Write-Host "    note: $msg" -ForegroundColor Yellow
}

# ─── Pre-flight ──────────────────────────────────────────────────────────────

Write-Step "Pre-flight checks"

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)
if (-not $isAdmin) {
    Write-Error "Not running as admin. winget installs need admin. Open PowerShell as Administrator and re-run."
    return
}
Write-Done "running as administrator"

# Drive choice — let phi put Code + vault on E: if C: is tight
if (-not $env:CLAUDE_CODE_ROOT) {
    Write-Host ""
    Write-Host "Code projects root:" -ForegroundColor White
    Write-Host "  default = C:\Code"
    Write-Host "  type a different absolute path (e.g. E:\Code) if C: is low on space"
    $choice = Read-Host "Code root [Enter for C:\Code]"
    $CodeRoot = if ($choice) { $choice } else { 'C:\Code' }
} else {
    $CodeRoot = $env:CLAUDE_CODE_ROOT
    Write-Note "CLAUDE_CODE_ROOT already set to: $CodeRoot"
}
[Environment]::SetEnvironmentVariable('CLAUDE_CODE_ROOT', $CodeRoot, 'User')
$env:CLAUDE_CODE_ROOT = $CodeRoot
Write-Done "CodeRoot: $CodeRoot"

if (-not $env:OBSIDIAN_VAULT_PATH) {
    # Default vault path to mirror the Code-root drive (Mind-Palace alongside Code/)
    $driveRoot = if ($CodeRoot -match '^([A-Z]:)\\') { $Matches[1] } else { $null }
    $defaultVault = if ($driveRoot -and $driveRoot -ne 'C:') { "$driveRoot\Obsidian\Mind-Palace" } else { "$HOME\Obsidian\Mind-Palace" }
    $choice = Read-Host "Mind-Palace vault path [Enter for $defaultVault]"
    $VaultPath = if ($choice) { $choice } else { $defaultVault }
} else {
    $VaultPath = $env:OBSIDIAN_VAULT_PATH
    Write-Note "OBSIDIAN_VAULT_PATH already set to: $VaultPath"
}
[Environment]::SetEnvironmentVariable('OBSIDIAN_VAULT_PATH', $VaultPath, 'User')
$env:OBSIDIAN_VAULT_PATH = $VaultPath
Write-Done "VaultPath: $VaultPath"

# ─── Phase 1: install tools ──────────────────────────────────────────────────

Write-Step "Phase 1 — Install Git, GitHub CLI, gitleaks, Node.js (winget)"

winget install --id Git.Git -e --silent --accept-source-agreements --accept-package-agreements
winget install --id GitHub.cli -e --silent --accept-source-agreements --accept-package-agreements
winget install --id zricethezav.gitleaks -e --silent --accept-source-agreements --accept-package-agreements
winget install --id OpenJS.NodeJS.LTS -e --silent --accept-source-agreements --accept-package-agreements
Write-Done "winget installs"

# Refresh PATH in current session (winget adds to PATH but PowerShell doesn't pick up automatically)
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')

Write-Step "Phase 1.4 — npm prefix + Claude Code via npm"

$npmPrefix = Join-Path $HOME 'AppData\Roaming\npm'
if (-not (Test-Path $npmPrefix)) {
    New-Item -ItemType Directory -Path $npmPrefix -Force | Out-Null
}
npm config set prefix $npmPrefix
Write-Done "npm prefix → $npmPrefix"

npm install -g @anthropic-ai/claude-code
Write-Done "Claude Code installed via npm"

# Refresh PATH again to pick up the npm prefix
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
if (-not (Test-Path "$npmPrefix\claude.cmd")) {
    Write-Note "claude.cmd not at $npmPrefix — npm prefix may not be on PATH yet. After this script: open a fresh PowerShell and run 'claude --version' to confirm."
}

# ─── Phase 2: configure git ──────────────────────────────────────────────────

Write-Step "Phase 2 — Configure git"

$gitName = git config --global user.name 2>$null
$gitEmail = git config --global user.email 2>$null

if (-not $gitName) {
    $gitName = Read-Host "Git user.name [e.g. Jenny Heine]"
    git config --global user.name $gitName
    Write-Done "git user.name → $gitName"
} else {
    Write-Done "git user.name already set: $gitName"
}
if (-not $gitEmail) {
    $gitEmail = Read-Host "Git user.email"
    git config --global user.email $gitEmail
    Write-Done "git user.email → $gitEmail"
} else {
    Write-Done "git user.email already set: $gitEmail"
}

git config --global init.defaultBranch main
git config --global pull.rebase true
git config --global core.autocrlf false
git config --global core.longpaths true
git config --global core.symlinks true
Write-Done "Windows-specific git knobs set (autocrlf=false, longpaths=true, symlinks=true, pull.rebase=true)"

# ─── Phase 2.3: gh auth (INTERACTIVE) ────────────────────────────────────────

Write-Step "Phase 2.3 — GitHub authentication"

$null = gh auth status 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Note "not authenticated — launching gh auth login (interactive)"
    Write-Note "answer: GitHub.com → HTTPS → Y → Login with web browser"
    gh auth login
} else {
    Write-Done "already authenticated"
    gh auth status
}

# ─── Phase 3: clone the config repo ──────────────────────────────────────────

Write-Step "Phase 3 — Clone otherjen/claude-config into `$HOME\.claude"

if (Test-Path "$HOME\.claude") {
    $backup = "$HOME\.claude.pre-migration-backup"
    if (Test-Path $backup) {
        Write-Error "Both `$HOME\.claude AND `$HOME\.claude.pre-migration-backup exist. Resolve manually, then re-run."
        return
    }
    Write-Note "moving existing `$HOME\.claude → $backup (non-destructive)"
    Move-Item "$HOME\.claude" $backup
}

gh repo clone claude-config "$HOME\.claude"
Write-Done "cloned"

Push-Location "$HOME\.claude"
try {
    git config --local core.hooksPath git-hooks
    Write-Done "gitleaks pre-commit hook wired (core.hooksPath → git-hooks)"

    if (Test-Path "$HOME\.claude.pre-migration-backup\.credentials.json") {
        Copy-Item "$HOME\.claude.pre-migration-backup\.credentials.json" "$HOME\.claude\.credentials.json"
        Write-Done "restored .credentials.json from backup"
    }
} finally {
    Pop-Location
}

# ─── Hand-off ────────────────────────────────────────────────────────────────

Write-Host ""
Write-Host "════════════════════════════════════════════════════════════════════════" -ForegroundColor Green
Write-Host " ✅ Bootstrap complete — Phases 1-3 done." -ForegroundColor Green
Write-Host "════════════════════════════════════════════════════════════════════════" -ForegroundColor Green
Write-Host ""
Write-Host "What's set up:" -ForegroundColor White
Write-Host "  ✓ Git, GitHub CLI, gitleaks, Node.js"
Write-Host "  ✓ Claude Code (via npm)"
Write-Host "  ✓ Git configured for Windows (autocrlf=false, longpaths=true, symlinks=true)"
Write-Host "  ✓ GitHub authenticated"
Write-Host "  ✓ otherjen/claude-config cloned to `$HOME\.claude"
Write-Host "  ✓ gitleaks pre-commit hook active"
Write-Host "  ✓ CLAUDE_CODE_ROOT  = $CodeRoot"
Write-Host "  ✓ OBSIDIAN_VAULT_PATH = $VaultPath"
Write-Host ""
Write-Host "Next step — close this admin PowerShell, open a regular PowerShell, then:" -ForegroundColor Cyan
Write-Host ""
Write-Host "  claude" -ForegroundColor White
Write-Host ""
Write-Host "Once inside Claude Code, paste this prompt to drive Phases 4-9:" -ForegroundColor Cyan
Write-Host ""
Write-Host "─────────────────────────────────────────────────────────────────────────"
Write-Host @'
Read $HOME\.claude\docs\migration-2026-04\09-windows-complete-setup.html
and execute each phase on my behalf in order, starting from Phase 4.

For each phase:
1. Read the phase content from the HTML guide.
2. Run the session-variable setup snippet first (top of "Before you
   begin") so $CodeRoot and $VaultPath resolve.
3. Run the commands. Substitute $CodeRoot / $VaultPath where used.
4. Run the verification step. Surface PASS/FAIL clearly — don't fake
   success.
5. PAUSE for interactive steps (Anthropic first-run, browser auth) —
   tell me what to do and wait until I say "continue".
6. Confirm before destructive ops (Remove-Item -Recurse, gh repo
   delete, winget uninstall).
7. For Phase 4 trigger tests: surface the prompts + expected signals
   from the guide so I can run them in fresh Claude Code sessions
   myself.
8. End each phase with: "Phase N done — verified [items]. Continue?"
'@ -ForegroundColor White
Write-Host "─────────────────────────────────────────────────────────────────────────"
Write-Host ""

Set-Location $HOME
