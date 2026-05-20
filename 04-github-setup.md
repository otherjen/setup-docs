# Guide 04 — Create the private GitHub repo and push Mac config

**Goal:** Turn `~/.claude/` on the Mac into a private GitHub repo. This is the master copy that the Windows machine will clone in Guide 05.

**Prerequisites:** Guides 01, 02, 03 complete. Backup script has created at least one `.bak` file.

**Estimated time:** 30 minutes.

**Machine:** Mac only.

---

## 0. Git beginner primer (read this first)

If you're new to git, the mental model is:
- **Working directory** = files you can see in Finder
- **Staging area** = files you've marked ready to commit (`git add`)
- **Local repo** = committed snapshots on your Mac (`git commit`)
- **Remote repo** = committed snapshots on GitHub (`git push`)

Daily loop forever after setup: `git pull` → edit → `git add -A` → `git commit -m "what I did"` → `git push`.

---

## 1. Install prerequisites

```bash
# Check if installed
git --version          # should be 2.40+
gh --version           # GitHub CLI

# If missing:
brew install git gh
```

---

## 2. One-time git config

```bash
git config --global user.name "Jenny Heine"
git config --global user.email "thejenzen@gmail.com"   # or your preferred GitHub email
git config --global init.defaultBranch main
git config --global pull.rebase true                    # cleaner two-machine history
git config --global core.autocrlf input                 # Mac setting; Windows gets different value in Guide 05
```

Verify:
```bash
git config --global --list
```

---

## 3. Authenticate with GitHub

```bash
gh auth login
```

Answer the prompts:
- **GitHub.com** (not Enterprise)
- **HTTPS** (not SSH — simpler for beginners)
- **Y** (authenticate git with GitHub credentials)
- **Login with a web browser** → press Enter, copy the 8-char code, browser opens, paste code, authorize

Verify:
```bash
gh auth status
```

Should show "Logged in to github.com as <username>".

---

## 4. Create `.gitignore` and `.gitattributes`

In `~/.claude/`:

```bash
cat > ~/.claude/.gitignore <<'EOF'
# Secrets — NEVER commit
.credentials.json
settings.local.json
*.env
*.env.*
!*.env.example

# Transient state — machine-specific
projects/
sessions/
todos/
statsig/
shell-snapshots/
ide/
logs/
*.log
history
history.jsonl
__store.db
*.db

# Backups (local only, git provides remote history)
backups/
backup.log

# OS cruft
.DS_Store
Thumbs.db
Zone.Identifier
desktop.ini

# Pre-migration safety copy
.claude.pre-migration-backup/
migration-source/
EOF
```

```bash
cat > ~/.claude/.gitattributes <<'EOF'
* text=auto eol=lf
*.ps1 text eol=crlf
*.cmd text eol=crlf
*.bat text eol=crlf
*.sh text eol=lf
EOF
```

The `.gitattributes` file prevents Windows from mangling line endings in CLAUDE.md and agent files.

---

## 5. Audit what will be committed BEFORE committing

```bash
cd ~/.claude
git init
git add .
git status
```

**Carefully read the `git status` output.** You should see:
- `.gitignore`
- `.gitattributes`
- `CLAUDE.md`
- `agents/` with 8 files
- `agent-docs/` (if created in Guide 01)
- `memory/` with your modules
- `backup-claude-md.sh`
- `commands/` (if it exists)
- `settings.json` (if it exists)

You should **NOT** see:
- `.credentials.json`
- `projects/`, `sessions/`, `todos/`, `statsig/`, `shell-snapshots/`, `ide/`
- `backups/` or `backup.log`
- Any `.DS_Store`

If anything secret or transient shows up: STOP. Fix `.gitignore`, run `git rm --cached <file>`, re-check.

---

## 6. Scan for secrets one more time

```bash
brew install gitleaks
cd ~/.claude
gitleaks detect --source . --no-git
```

If it finds anything, fix before committing. Common false positives: example API keys in documentation text. Real hits: actual tokens in settings.json, credentials in CLAUDE.md.

---

## 7. First commit

```bash
cd ~/.claude
git commit -m "initial claude-config: agents, global CLAUDE.md, memory modules, backup script"
git log --oneline
```

---

## 8. Create the private repo on GitHub and push

```bash
cd ~/.claude
gh repo create claude-config --private --source=. --remote=origin --push
```

What this does:
- Creates `github.com/<your-username>/claude-config` as **private**
- Adds it as remote `origin`
- Pushes the current branch (`main`) to it

Verify:
```bash
gh repo view claude-config --web
```

Opens the repo in your browser. Confirm:
- Repo is private (lock icon next to name)
- Files are there
- No `.credentials.json`, no `projects/`, no secrets

---

## 9. Turn on push protection (belt-and-suspenders secret prevention)

In the browser on the repo page:
- Settings → Code security → **Push protection** → Enable
- Also enable **Secret scanning** if available on free tier

This blocks future pushes that contain detected secrets.

---

## 10. Verification

```bash
cd ~/.claude
git status                    # should say "working tree clean"
git remote -v                 # should show origin pointing to github.com/.../claude-config
git log --oneline             # should show your initial commit
```

Edit `CLAUDE.md`, add a comment like `<!-- sync test -->`, then:

```bash
git add CLAUDE.md
git commit -m "test: sync check"
git push
gh repo view claude-config --web
```

Confirm the change appears on GitHub. Then remove the test comment and push again.

---

## 11. Report back to phi

- Repo URL: `https://github.com/<username>/claude-config`
- Confirm private
- Confirm push protection enabled
- Confirm `git status` is clean
- Note any files you had to add to `.gitignore` that weren't in the template

---

## Rollback

**Delete the remote repo:**
```bash
gh repo delete claude-config --yes
```

**Remove git tracking from local:**
```bash
cd ~/.claude
rm -rf .git .gitignore .gitattributes
```

The local files are untouched — only the git metadata goes away.

---

**Next guide:** `05-windows-clone.md` — set up the Windows machine to clone this repo.
