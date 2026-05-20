# Guide 08 — Automate "new project = new GitHub repo"

**Goal:** A single command that bootstraps a new project: folder + git init + starter CLAUDE.md + .gitignore + README + private GitHub repo + first push. Works on Mac (bash) and Windows (PowerShell).

**Prerequisites:** Guides 01–07 complete. `gh` authenticated on both machines.

**Estimated time:** 30 minutes.

---

## 1. Create the starter template in the repo

Templates live in the `claude-config` repo so both machines have the same starters.

```bash
cd ~/.claude
mkdir -p project-templates/default
```

### `~/.claude/project-templates/default/CLAUDE.md`

```markdown
# {{PROJECT_NAME}}

<!-- Project-specific memory. Global + category memory is inherited automatically. -->

## Purpose
<!-- One sentence: what this project does, who it's for. -->

## Architecture notes
<!-- Non-obvious design decisions. -->

## Conventions
<!-- Project-specific patterns that diverge from global defaults. -->

## Known quirks
<!-- Gotchas future-you will forget. -->
```

### `~/.claude/project-templates/default/.gitignore`

```gitignore
# Secrets
.env
.env.*
!.env.example

# OS
.DS_Store
Thumbs.db

# Editors
.vscode/
.idea/
*.swp

# Deps / build (uncomment as needed)
# node_modules/
# dist/
# build/
# __pycache__/
# *.pyc
# .venv/
# venv/
```

### `~/.claude/project-templates/default/README.md`

```markdown
# {{PROJECT_NAME}}

Short description.

## Setup
...

## Usage
...
```

### `~/.claude/project-templates/default/.gitattributes`

```gitattributes
* text=auto eol=lf
*.ps1 text eol=crlf
*.cmd text eol=crlf
*.bat text eol=crlf
*.sh text eol=lf
```

Commit the templates:

```bash
cd ~/.claude
git add project-templates/
git commit -m "add default project template"
git push
```

---

## 2. Mac — bash function `new-project`

Add to `~/.zshrc` (or `~/.bashrc`):

```bash
# Usage: new-project <category> <name> [--public]
#   category: Witzenschaftler | YZ | GC-Hub
#   name: kebab-case project name
new-project() {
  local category="$1"
  local name="$2"
  local visibility="${3:-private}"
  [[ "$visibility" == "--public" ]] && visibility="public" || visibility="private"

  if [[ -z "$category" || -z "$name" ]]; then
    echo "Usage: new-project <Witzenschaftler|YZ|GC-Hub> <name> [--public]" >&2
    return 1
  fi

  case "$category" in
    Witzenschaftler|YZ|GC-Hub) ;;
    *) echo "Invalid category: $category" >&2; return 1 ;;
  esac

  local root="$HOME/Code/$category/$name"
  if [[ -e "$root" ]]; then
    echo "Already exists: $root" >&2
    return 1
  fi

  local template="$HOME/.claude/project-templates/default"
  mkdir -p "$root"
  cp -R "$template"/. "$root"/

  # Substitute project name
  find "$root" -type f \( -name '*.md' -o -name 'README*' \) -exec \
    sed -i '' "s/{{PROJECT_NAME}}/$name/g" {} \;

  cd "$root" || return 1

  git init -q
  git add -A
  git commit -q -m "initial commit"

  gh repo create "$name" --"$visibility" --source=. --remote=origin --push
  echo "✓ created $root"
  echo "✓ pushed to github.com/$(gh api user -q .login)/$name ($visibility)"
}
```

Reload: `source ~/.zshrc`.

Test:
```bash
new-project Witzenschaftler test-project
cd ~/Code/Witzenschaftler/test-project
gh repo view --web
# If all looks good:
cd ~ && rm -rf ~/Code/Witzenschaftler/test-project
gh repo delete test-project --yes
```

---

## 3. Windows — PowerShell function `New-Project`

Find your PowerShell profile:

```powershell
$PROFILE
# If it doesn't exist:
New-Item -ItemType File -Path $PROFILE -Force
```

Add to `$PROFILE`:

```powershell
function New-Project {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateSet('Witzenschaftler','YZ','GC-Hub')]
        [string]$Category,
        [Parameter(Mandatory)][string]$Name,
        [switch]$Public
    )

    $visibility = if ($Public) { 'public' } else { 'private' }
    $root = Join-Path 'C:\Code' (Join-Path $Category $Name)

    if (Test-Path $root) { throw "Already exists: $root" }

    $template = Join-Path $HOME '.claude\project-templates\default'
    New-Item -ItemType Directory -Path $root -Force | Out-Null
    Copy-Item -Path (Join-Path $template '*') -Destination $root -Recurse -Force

    # Substitute project name (PowerShell -replace is regex; escape carefully)
    Get-ChildItem $root -Recurse -File -Include '*.md','README*' | ForEach-Object {
        (Get-Content $_.FullName -Raw) -replace '\{\{PROJECT_NAME\}\}', $Name |
            Set-Content $_.FullName -NoNewline
    }

    Push-Location $root
    try {
        git init -q
        git add -A
        git commit -q -m "initial commit"
        gh repo create $Name --$visibility --source=. --remote=origin --push
        $user = gh api user -q .login
        Write-Host "✓ created $root"
        Write-Host "✓ pushed to github.com/$user/$Name ($visibility)"
    } finally {
        Pop-Location
    }
}
```

Reload: `. $PROFILE`.

Test:
```powershell
New-Project -Category YZ -Name test-project
cd C:\Code\YZ\test-project
gh repo view --web
# Cleanup:
cd ~; Remove-Item C:\Code\YZ\test-project -Recurse -Force
gh repo delete test-project --yes
```

---

## 4. Optional — Claude Code slash command

For invoking from inside a Claude Code session:

```bash
cat > ~/.claude/commands/new-project.md <<'EOF'
---
description: Bootstrap a new project folder + GitHub repo (private by default)
---

Ask the user for:
1. Category (Witzenschaftler / YZ / GC-Hub)
2. Project name (kebab-case)
3. Visibility (private unless they say public)

Then execute:
```bash
new-project <category> <name>
```

Verify the repo was created and `cd` into it. Report the new path and GitHub URL.
EOF

cd ~/.claude
git add commands/new-project.md
git commit -m "add /new-project slash command"
git push
```

Usage inside Claude Code:
```
/new-project
```

---

## 5. Verification

Create a real new project to confirm the whole flow:

```bash
new-project YZ hubspot-experiments
```

Expected:
- `~/Code/YZ/hubspot-experiments/` exists with CLAUDE.md, README.md, .gitignore, .gitattributes
- `git log` shows one commit
- `gh repo view` opens the private repo on GitHub
- Pulling on the other machine works: `cd ~/Code/YZ && gh repo clone hubspot-experiments`

---

## 6. Report back to phi

- Template committed to `~/.claude/project-templates/default/`
- Mac bash function installed and tested
- Windows PowerShell function installed and tested
- Optional: slash command installed
- One real project created end-to-end as final verification

---

## Rollback

Remove from shell profile(s):
```bash
# Edit ~/.zshrc → delete new-project function block
# Edit $PROFILE on Windows → delete New-Project function block
```

Delete templates:
```bash
cd ~/.claude
git rm -r project-templates/
git commit -m "remove templates"
git push
```

---

## What's next (no more guides)

The migration is complete. Ongoing maintenance:

**Daily:** git pull at start of editing session, git push at end. That's it.

**When Anthropic adds new transient folders to `~/.claude/`:** run `git status` occasionally, add new entries to `.gitignore` as needed.

**When a new agent is created:** drop the `.md` into `~/.claude/agents/`, commit, push. Available on other machine after `git pull`.

**When memory modules grow unwieldy:** split a module into smaller modules, update imports in main `CLAUDE.md`.

**When starting a new project:** `new-project <category> <name>` and go.
