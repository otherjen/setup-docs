# Guide 01 — Consolidate all sub-agents into `~/.claude/agents/`

**Goal:** Move every scattered agent `.md` file into one flat `~/.claude/agents/` folder with proper YAML frontmatter, kebab-case filenames, and specific descriptions that route reliably.

**Prerequisites:** None. This is the first step.

**Estimated time:** 30–45 minutes (depends on how much the existing agent files need cleanup).

**Machine:** Mac (the Google Drive source of truth). Do NOT touch the Windows machine yet.

---

## 0. Pre-flight safety

Before moving anything, take a snapshot:

```bash
cp -R ~/.claude ~/.claude.pre-migration-backup
ls -la ~/.claude.pre-migration-backup
```

If anything goes wrong in this guide, `rm -rf ~/.claude && mv ~/.claude.pre-migration-backup ~/.claude` restores the original state.

Also back up the Drive-based folders to a local copy so we're not editing inside Drive while Drive is syncing:

```bash
DRIVE="$HOME/Library/CloudStorage/GoogleDrive-thejenzen@gmail.com/My Drive"
mkdir -p ~/migration-source
cp -R "$DRIVE/.claude" ~/migration-source/drive-claude-root
cp -R "$DRIVE/private-agents" ~/migration-source/drive-private-agents
ls ~/migration-source/
```

From here on, we work **only** in `~/.claude/` and `~/migration-source/` — never directly in the Drive folder.

---

## 1. Inventory what exists

Run this to see every agent file in both locations:

```bash
find ~/migration-source -type f -name '*.md' | sort
```

Expected agents based on current known state:
- **Aokbab** (`.claude/agents/` or root of Drive `.claude`)
- **Rin** (same location)
- **Tawan** (`private-agents/tawan/`)
- **Thara** (`private-agents/thara/`)
- **Din, Apo, Lom, Fai** (Watinwanich team, `private-agents/Watinwanich/`)

If any are missing or extras appear, STOP and report back to phi before continuing.

---

## 2. Create the target folder

```bash
mkdir -p ~/.claude/agents
ls -la ~/.claude/agents
```

---

## 3. For each agent: copy, rename, and add/fix frontmatter

Agent filenames must be **lowercase kebab-case** and the `name:` field in frontmatter must match the filename stem.

For each of the 8 agents, do this loop:

1. Copy the current `.md` to `~/.claude/agents/<kebab-name>.md`.
2. Open it and ensure the top of the file is valid YAML frontmatter:

```markdown
---
name: aokbab
description: Use PROACTIVELY for <specific-trigger>. MUST BE USED when <concrete-situation>.
tools: Read, Edit, Bash, Grep, Glob
model: inherit
---

You are Aokbab...
(rest of the system prompt unchanged)
```

3. The **description is the most important field** — Claude auto-routes by matching the user's request against every agent's description. Generic descriptions cause wrong-agent routing. Each description MUST:
   - Start with "Use PROACTIVELY for…" or "MUST BE USED when…"
   - Name **specific triggers** (keywords, task types, file patterns) unique to that agent
   - Be 1–3 sentences, not a paragraph

4. Tool scoping — be deliberate:
   - **Coding agents (Aokbab, Rin):** `Read, Edit, Write, Bash, Grep, Glob`
   - **Trello agents (Tawan, Thara):** `Read, WebFetch` only — NO `Bash`, NO `Edit`
   - **Watinwanich team (Din, Apo, Lom, Fai):** depends on each one's purpose; ask phi if unclear
   - Omitting `tools:` entirely grants ALL tools including Bash — only do this if you mean it.

5. Keep `model: inherit` on all of them to respect phi's current-session model choice.

### Target filenames

| Kebab filename | Agent |
|---|---|
| `aokbab.md` | Aokbab (coding) |
| `rin.md` | Rin (coding) |
| `tawan.md` | Tawan (Trello) |
| `thara.md` | Thara (Trello) |
| `din.md` | Din 🌿 (Watinwanich) |
| `apo.md` | Apo 🌊 (Watinwanich) |
| `lom.md` | Lom 🌪️ (Watinwanich) |
| `fai.md` | Fai 🔥 (Watinwanich) |

---

## 4. Preserve agent identity documents

If any agent folder contained **additional files** beyond the main `.md` (e.g., persona backstory docs, workflow notes, reference files), those don't belong in `~/.claude/agents/` — that folder is for agent definitions only.

Create a preservation folder and move those there:

```bash
mkdir -p ~/.claude/agent-docs
# For each extra file:
# cp ~/migration-source/drive-private-agents/tawan/workflow-notes.md ~/.claude/agent-docs/tawan-workflow-notes.md
```

Then reference them from the agent's system prompt body with `@~/.claude/agent-docs/<filename>` if they were being loaded via import.

---

## 5. Verification

```bash
ls -la ~/.claude/agents/
```

Should show exactly 8 `.md` files, kebab-case, no subfolders.

For each file, confirm the frontmatter parses:

```bash
for f in ~/.claude/agents/*.md; do
  echo "=== $f ==="
  head -10 "$f"
  echo
done
```

Every file should open with `---`, have `name:` matching the filename stem, have a `description:` starting with "Use PROACTIVELY" or "MUST BE USED", and have a closing `---`.

Then launch Claude Code and run:

```
/agents
```

All 8 should appear in the list. If any are missing, the YAML frontmatter is malformed — fix and re-check.

Finally, test routing with a trigger phrase for each agent:

> "Aokbab, refactor this function"  → should invoke Aokbab
> "Check my Trello board" → should auto-route to Tawan or Thara (whichever description matches more specifically)

---

## 6. Clean up the old locations (ONLY after verification passes)

**Do NOT delete the Drive source folders yet** — we keep them as archive until Guide 06.

Just remove the now-duplicate copies from `~/.claude/` root if they exist there:

```bash
# If old agents live loose in ~/.claude/ root, delete those specific files
# (leave subfolders alone — CLAUDE.md, commands/, etc. are handled in later guides)
```

Do NOT yet touch `~/private-agents/` — that's the source of truth for those agents until we're 100% sure the new location works. Delete it in Guide 06.

---

## 7. What to tell phi when done

Report back:
- Count of agents migrated (should be 8)
- Any frontmatter cleanup that was needed
- Any extra files found (sent to `agent-docs/`)
- Confirmation that `/agents` lists all 8
- One trigger phrase per agent that successfully routed

---

## Rollback

```bash
rm -rf ~/.claude/agents ~/.claude/agent-docs
# If you also touched ~/.claude root files:
rm -rf ~/.claude && mv ~/.claude.pre-migration-backup ~/.claude
```

---

**Next guide:** `02-merge-memory.md` — consolidate scattered CLAUDE.md files into one global source.
