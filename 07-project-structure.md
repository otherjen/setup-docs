# Guide 07 — Set up the three project root folders

**Goal:** Create `~/Code/Witzenschaftler/`, `~/Code/YZ/`, `~/Code/GC-Hub/` with category-level `CLAUDE.md` files, move existing projects into the right homes, mirror the structure on Windows.

**Prerequisites:** Guides 01–06 complete.

**Estimated time:** 60–120 minutes (depends on how many existing projects need relocating).

**Machine:** Mac first, then Windows.

---

## 1. Create the structure on Mac

```bash
mkdir -p ~/Code/Witzenschaftler ~/Code/YZ ~/Code/GC-Hub
ls -la ~/Code/
```

**Do NOT `git init` these folders.** They're organizational parents, not tracked. Per-project repos go inside them.

---

## 2. Inventory existing projects

Find where current projects live:

```bash
find ~ -maxdepth 4 -type d -name '.git' 2>/dev/null | grep -v node_modules | grep -v '.claude' | sort
```

Also check common locations phi uses:

```bash
ls ~/Documents 2>/dev/null
ls ~/Desktop 2>/dev/null
ls ~/Library/CloudStorage/GoogleDrive-*/My\ Drive/projects 2>/dev/null
ls ~/Library/CloudStorage/GoogleDrive-*/My\ Drive/ 2>/dev/null | grep -v ARCHIVED
```

Build a classification list — show to phi:

```markdown
# Project relocation plan

## → Witzenschaftler (private)
- ~/current/path/project-a → ~/Code/Witzenschaftler/project-a

## → YZ (work)
- ~/current/path/hubkeeping → ~/Code/YZ/hubkeeping
- ~/current/path/phonemondo-tools → ~/Code/YZ/phonemondo-tools

## → GC-Hub (gaycorn.club)
- ~/current/path/qmdb → ~/Code/GC-Hub/qmdb

## Uncertain — ask phi
- ~/weird/path/something
```

Get phi's approval before moving anything.

---

## 3. Move projects (not copy — preserve git history)

For each project, **move** the folder. Don't copy — git history lives inside `.git/` and moves with the folder. If it's a local-only repo with no remote, the move is fine. If it has a GitHub remote, the remote is unaffected by a local move.

```bash
# Example:
mv ~/old-location/hubkeeping ~/Code/YZ/hubkeeping
cd ~/Code/YZ/hubkeeping
git status                           # should still be a valid repo
git remote -v                        # if any remote, still points correctly
```

**If a project currently lives in Google Drive**, the move is the right answer — get it out of Drive. Symlinks left behind in Drive are fine (broken symlinks self-destruct on next sync or can be deleted manually).

---

## 4. Write category-level `CLAUDE.md` files

Each category folder gets a `CLAUDE.md` that applies to every project underneath. Claude Code picks these up automatically via upward directory walk.

### `~/Code/Witzenschaftler/CLAUDE.md`

```markdown
# Witzenschaftler — private projects

Context shared by all projects in this folder.

## Purpose
Personal side projects, experiments, learning.

## Defaults
- No external dependencies without reason
- Privacy over convenience
- Quick iteration over polish

## Preferred agents
- Aokbab & Rin for coding
- Kee (chat) for planning and research
```

### `~/Code/YZ/CLAUDE.md`

```markdown
# YZ — yoozoo GmbH work

Context shared by all work projects.

## Company context
- yoozoo GmbH
- Product ecosystem: HubSpot CRM, Phonemondo/Placetel telephony, internal tooling
- Colleagues: Cenk Bellican, Eduard Leier, Silke Leder, Sebastian Hoherz
- Sales agents vs. cold-calling team (Silke, Andrea) distinction matters for reports

## Conventions
@~/.claude/memory/hubspot-conventions.md
@~/.claude/memory/telephony-context.md
@~/.claude/memory/email-deliverability.md

## Preferred agents
- Aokbab & Rin for coding
- Tawan for one Trello board, Thara for the other — strict isolation
```

### `~/Code/GC-Hub/CLAUDE.md`

```markdown
# GC-Hub — gaycorn.club projects

## Purpose
Projects connected to gaycorn.club (QMDB and others).

## Conventions
- Community-oriented tone in all user-facing copy
- Privacy and safety are non-negotiable design constraints

## Preferred agents
- Aokbab & Rin for coding
- Kee for planning
```

Adjust each to match phi's actual context — these are starting templates.

---

## 5. Per-project CLAUDE.md (optional, project-specific only)

A project gets its own `./CLAUDE.md` **only if** it has context genuinely specific to that project — architecture notes, domain glossary, deploy quirks, test conventions.

Memory hierarchy when Claude Code runs inside the project:
1. Global `~/.claude/CLAUDE.md` (+ imported modules) — always loaded
2. `~/Code/YZ/CLAUDE.md` (category) — loaded via upward walk
3. `~/Code/YZ/hubkeeping/CLAUDE.md` (project) — loaded if present
4. `~/Code/YZ/hubkeeping/src/CLAUDE.md` (subtree) — loaded lazily if files in subtree are read

All four stack. More specific wins on conflict.

---

## 6. Mirror the structure on Windows

```powershell
New-Item -ItemType Directory -Path "C:\Code\Witzenschaftler" -Force
New-Item -ItemType Directory -Path "C:\Code\YZ" -Force
New-Item -ItemType Directory -Path "C:\Code\GC-Hub" -Force
```

**Strongly prefer `C:\Code\` over `C:\Users\<you>\Documents\Code\`.**
- Documents is often OneDrive-synced → file locking during builds, sync conflicts
- Short path avoids Windows 260-char limit biting `node_modules`
- Matches the tilde-equivalent position on Mac for muscle memory

Move Windows-side projects into the right category. If a project needs to exist on both machines, it needs a GitHub remote — clone on both sides rather than syncing the folder.

Category-level `CLAUDE.md` files: either commit them to the `claude-config` repo at a known location and symlink, OR create them independently on each machine with identical content. Simplest option: **put them in the `claude-config` repo under `~/.claude/project-claude-md/`** and either symlink or copy into the `~/Code/` category folders.

**Recommended approach — copy on setup, not symlink:**

```bash
# In ~/.claude/ repo, add:
mkdir -p ~/.claude/project-claude-md
# Write the three category templates into:
#   ~/.claude/project-claude-md/Witzenschaftler.md
#   ~/.claude/project-claude-md/YZ.md
#   ~/.claude/project-claude-md/GC-Hub.md

# Commit to repo
cd ~/.claude
git add project-claude-md/
git commit -m "add category-level CLAUDE.md templates"
git push

# Then install to ~/Code/:
cp ~/.claude/project-claude-md/Witzenschaftler.md ~/Code/Witzenschaftler/CLAUDE.md
cp ~/.claude/project-claude-md/YZ.md ~/Code/YZ/CLAUDE.md
cp ~/.claude/project-claude-md/GC-Hub.md ~/Code/GC-Hub/CLAUDE.md
```

On Windows, after `git pull` brings down `project-claude-md/`:

```powershell
Copy-Item "$HOME\.claude\project-claude-md\Witzenschaftler.md" "C:\Code\Witzenschaftler\CLAUDE.md"
Copy-Item "$HOME\.claude\project-claude-md\YZ.md" "C:\Code\YZ\CLAUDE.md"
Copy-Item "$HOME\.claude\project-claude-md\GC-Hub.md" "C:\Code\GC-Hub\CLAUDE.md"
```

If phi later edits one of these, the workflow is: edit in `~/.claude/project-claude-md/`, commit, push, pull on other machine, re-copy. Slightly manual but avoids symlink complications.

---

## 7. Per-project `.env` handling (reminder for future projects)

In each project repo:

```bash
echo ".env" >> .gitignore
echo ".env.*" >> .gitignore
echo "!.env.example" >> .gitignore

# Create a template with empty values
cp .env .env.example   # then manually remove real values from .env.example
```

For loading: `direnv` (install via `brew install direnv` / `winget install direnv`) + `.envrc` file is the cleanest.

Global gitignore (applies to every repo on the machine):

```bash
git config --global core.excludesFile ~/.gitignore_global
cat > ~/.gitignore_global <<'EOF'
.DS_Store
Thumbs.db
*.log
.env
.env.*
!.env.example
.vscode/
.idea/
EOF
```

---

## 8. Verification

```bash
ls ~/Code/Witzenschaftler ~/Code/YZ ~/Code/GC-Hub
cat ~/Code/YZ/CLAUDE.md
```

Launch Claude Code inside one of the moved projects:

```bash
cd ~/Code/YZ/hubkeeping
claude
```

Then inside Claude Code:

```
/memory
```

Should show: global CLAUDE.md imports + YZ category CLAUDE.md + project CLAUDE.md (if exists), all stacked.

Ask a test question that requires combined context:

> "What HubSpot custom property should I use for tracking Octopus customer conversions?"

Should answer correctly using merged memory.

---

## 9. Report back to phi

- Three category folders created on both machines
- Projects relocated with git history intact (list each one)
- Category `CLAUDE.md` files installed
- `/memory` shows full stack (global → category → project)
- Any uncertain relocations resolved with phi
- Global gitignore configured

---

## Rollback

Moving projects back to original locations:

```bash
mv ~/Code/YZ/hubkeeping ~/old-location/hubkeeping
# etc.
```

Category folders can just be deleted if empty:

```bash
rmdir ~/Code/YZ ~/Code/Witzenschaftler ~/Code/GC-Hub ~/Code
```

---

**Next guide:** `08-new-project-function.md` — automate "new project = new GitHub repo with starter CLAUDE.md".
