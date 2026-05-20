# Guide 02 — Consolidate memory into one global `~/.claude/CLAUDE.md`

**Goal:** Collect scattered CLAUDE.md content from all over the filesystem into ONE global source of truth at `~/.claude/CLAUDE.md`, organized into sections with `@import` modularization — **without losing a single line of meaningful content**.

**Prerequisites:** Guide 01 complete (agents consolidated and verified).

**Estimated time:** 60–120 minutes. Do NOT rush this — memory loss is unrecoverable.

**Machine:** Mac only.

---

## 🛑 Core safety principle

**No source file is deleted or modified during this guide.** Sources are only *copied from* and later *archived* (renamed in place). The archive itself is not deleted for 30+ days. Every source file's content must be accounted for in the merge plan — either merged, intentionally skipped (with reason), or kept as project-level.

If at any point the accounting is unclear, STOP and report to phi.

---

## 0. Pre-flight

```bash
[ -f ~/.claude/CLAUDE.md ] && cp ~/.claude/CLAUDE.md ~/.claude/CLAUDE.md.pre-merge.bak
mkdir -p ~/migration-source/memory-audit
```

---

## 1. Find every CLAUDE.md AND every memory-like file

Memory isn't always called `CLAUDE.md`. Search broadly:

```bash
# Primary target
find ~ -name 'CLAUDE.md' -type f 2>/dev/null | grep -v node_modules | grep -v '.pre-merge.bak' | sort > ~/migration-source/memory-audit/inventory-claude-md.txt

# Known siblings that often contain memory content
find ~ -type f \( -name 'CLAUDE.local.md' -o -name '.claude/memory*' -o -name '*.claude.md' \) 2>/dev/null | grep -v node_modules | sort > ~/migration-source/memory-audit/inventory-siblings.txt

# Also check the Drive backup from Guide 01
find ~/migration-source -name 'CLAUDE.md' -o -name 'CLAUDE.local.md' 2>/dev/null | sort > ~/migration-source/memory-audit/inventory-drive.txt

# Combine into master inventory
cat ~/migration-source/memory-audit/inventory-*.txt | sort -u > ~/migration-source/memory-audit/INVENTORY-ALL.txt
cat ~/migration-source/memory-audit/INVENTORY-ALL.txt
```

Show this master list to phi before going further. Confirm no paths are missing.

---

## 2. Snapshot every source file with hash and line count

For each file in the inventory, capture path, SHA256 hash, line count, first 3 lines:

```bash
AUDIT=~/migration-source/memory-audit
: > "$AUDIT/snapshot.tsv"
echo -e "path\tsha256\tlines\tfirst_3_lines" >> "$AUDIT/snapshot.tsv"

while IFS= read -r f; do
  [ -f "$f" ] || continue
  hash=$(shasum -a 256 "$f" | awk '{print $1}')
  lines=$(wc -l < "$f" | tr -d ' ')
  first3=$(head -3 "$f" | tr '\n' '|')
  printf "%s\t%s\t%s\t%s\n" "$f" "$hash" "$lines" "$first3" >> "$AUDIT/snapshot.tsv"
done < "$AUDIT/INVENTORY-ALL.txt"

column -t -s $'\t' "$AUDIT/snapshot.tsv" | less -S
```

Then make a **full verbatim copy** of every source file into the audit folder, with its original path encoded in the filename:

```bash
while IFS= read -r f; do
  [ -f "$f" ] || continue
  safe=$(echo "$f" | sed 's|/|--|g' | sed 's|^--||')
  cp "$f" "$AUDIT/verbatim--$safe"
done < "$AUDIT/INVENTORY-ALL.txt"

ls "$AUDIT"/verbatim--*
```

These verbatim copies are your insurance. They never get modified. If anything is missing from the final merge, you can grep these.

---

## 3. Build a content inventory (every meaningful section listed)

For each source file, open it and list its top-level sections. This is manual work — no shortcut.

Create `~/migration-source/memory-audit/content-map.md`:

```markdown
# Content map — every section from every source

## Source: /Users/jennyheine/.../.claude/CLAUDE.md (Drive)
- Section "About me" — lines 1-15 — GLOBAL
- Section "Coding style" — lines 17-80 — MODULE:coding-style
- Section "HubSpot notes" — lines 82-150 — MODULE:hubspot-conventions
- Section "Current Phonemondo investigation" — lines 152-180 — UNCLEAR: keep or archive as stale?
- Section "Old Mailbird notes" — lines 182-200 — UNCLEAR: relevant?

## Source: /Users/jennyheine/.../private-agents/tawan/CLAUDE.md
- Section "Tawan persona" — lines 1-40 — AGENT:tawan (verify already in tawan.md)
- Section "Trello board conventions" — lines 42-80 — UNCLEAR: global? or project-level? ask phi
```

**For every section, tag exactly ONE of:**
- `GLOBAL` → short summary in main `~/.claude/CLAUDE.md`
- `MODULE:<n>` → specific memory module (e.g., `MODULE:coding-style`)
- `AGENT:<n>` → already captured in an agent file from Guide 01 (must verify in step 4)
- `PROJECT:<path>` → stays where it is as project-level memory
- `ARCHIVE-ONLY` → obsolete/stale, keep in archive but don't merge (phi must approve each one)
- `UNCLEAR` → flag for phi decision before proceeding

**Every line of every source file must be covered by a tag.** No unclassified content.

Show the full content-map to phi for approval. Do NOT proceed to step 5 without sign-off.

---

## 4. Verify AGENT-tagged content is actually in the agent files

For every section tagged `AGENT:<n>`, open `~/.claude/agents/<n>.md` (from Guide 01) and confirm the content is really there. If it was missed during Guide 01, fix it now — re-add to the agent file and note in the content-map.

```bash
grep -F "distinctive phrase from tawan content" ~/.claude/agents/tawan.md
# If not found, content is missing — add it back to the agent file
```

---

## 5. Write the memory modules

Create the module folder:

```bash
mkdir -p ~/.claude/memory
```

For each module identified in the content-map, write the file by **concatenating the tagged sections from the verbatim copies**, preserving wording. Do not paraphrase. Do not "clean up" — clean-up is a separate pass later, with phi's review.

Likely modules based on phi's known context (adjust per content-map — only create modules for which actual content exists):

- `~/.claude/memory/coding-style.md`
- `~/.claude/memory/powershell-style.md`
- `~/.claude/memory/hubspot-conventions.md`
- `~/.claude/memory/telephony-context.md` (Phonemondo/Placetel)
- `~/.claude/memory/email-deliverability.md` (Sophos/HubSpot)
- `~/.claude/memory/dnd-campaign.md`
- `~/.claude/memory/agent-ecosystem.md`

At the top of each module, add a provenance header:

```markdown
<!-- Merged from:
  - /original/path/to/source1.md (sections: Coding style)
  - /original/path/to/source2.md (sections: Python patterns)
  Merged on: 2026-04-22
-->

# Coding style

... content ...
```

---

## 6. Write the main `~/.claude/CLAUDE.md`

Main file stays short (~60–100 lines). It imports modules with `@~/.claude/memory/<file>.md`. Skeleton:

```markdown
# Global memory for phi

## About phi
- Name: Jenny Heine ("phi" in chat)
- Role: technical/ops at yoozoo GmbH
- Languages: German, English, Thai (occasional Lao) — code-switches freely
- Primary machine: Mac. Secondary: Windows.
- Tools: HubSpot, ClickUp, Phonemondo, Oura

## Communication
- Direct, concise; brief is beautiful
- Research before answering when uncertain; acknowledge uncertainty openly
- Catches confident guessing — verify, don't assume
- One clarifying question max, not a barrage

## Coding & tooling
@~/.claude/memory/coding-style.md
@~/.claude/memory/powershell-style.md

## Work context
@~/.claude/memory/hubspot-conventions.md
@~/.claude/memory/telephony-context.md
@~/.claude/memory/email-deliverability.md

## Personal projects
@~/.claude/memory/dnd-campaign.md

## Agent ecosystem
@~/.claude/memory/agent-ecosystem.md

## Project roots
- `~/Code/Witzenschaftler/` — private projects
- `~/Code/YZ/` — yoozoo work
- `~/Code/GC-Hub/` — gaycorn.club projects
```

Only reference modules that actually exist. Don't leave dangling imports.

---

## 7. 🔍 Loss check — the critical step

Verify NO meaningful content was dropped.

### 7a. Automated word-level coverage check

For each source file, check that its distinctive words appear somewhere in the target (main CLAUDE.md + all memory modules combined):

```bash
AUDIT=~/migration-source/memory-audit

# Concatenate all target content
cat ~/.claude/CLAUDE.md ~/.claude/memory/*.md > "$AUDIT/target-combined.txt"

# For each source verbatim, count distinctive word coverage in target
for src in "$AUDIT"/verbatim--*; do
  words=$(tr -c '[:alnum:]' '\n' < "$src" | awk 'length >= 5' | sort -u)
  total=$(echo "$words" | grep -c .)
  found=0
  missing=""
  miss_count=0
  while IFS= read -r w; do
    [ -z "$w" ] && continue
    if grep -qFi "$w" "$AUDIT/target-combined.txt"; then
      found=$((found+1))
    elif [ "$miss_count" -lt 15 ]; then
      missing="$missing$w\n"
      miss_count=$((miss_count+1))
    fi
  done <<< "$words"
  pct=$(awk "BEGIN { printf \"%.1f\", ($found/$total)*100 }")
  echo "=== $(basename "$src") ==="
  echo "   $found / $total distinctive words found in target ($pct%)"
  echo "   First missing words (for inspection):"
  echo -e "$missing" | head -15 | sed 's/^/     /'
  echo
done | tee "$AUDIT/loss-check-report.txt"
```

**Expected:** 85%+ coverage per source file is normal (missing 15% is usually stopwords or intentionally-archived content). Below 70% → content was probably dropped, inspect the missing words.

Missing-word list containing **proper nouns** (client names, agent names, tool names, custom property names) is a **red flag**. Common/generic words missing is usually fine.

### 7b. Manual spot-check

Pick specific facts that phi would expect Claude to know. Search each in target:

```bash
grep -ri "CONTAINS_TOKEN" ~/.claude/CLAUDE.md ~/.claude/memory/
grep -ri "Phonemondo" ~/.claude/CLAUDE.md ~/.claude/memory/
grep -ri "Aokbab" ~/.claude/CLAUDE.md ~/.claude/memory/
grep -ri "Sophos" ~/.claude/CLAUDE.md ~/.claude/memory/
grep -ri "last_octopus_customer_date" ~/.claude/CLAUDE.md ~/.claude/memory/
grep -ri "Watinwanich" ~/.claude/CLAUDE.md ~/.claude/memory/
```

Each should return at least one hit. Zero hits → content missing → find in verbatim copies and add to appropriate module.

### 7c. Present the loss-check report to phi

Show percentages and any red-flag missing words. Phi decides if coverage is acceptable before proceeding.

---

## 8. Functional test with Claude Code

Launch Claude Code and run:

```
/memory
```

The main CLAUDE.md opens. Imports should be expanded — scroll through and confirm content from each module appears inline (not literal `@~/...` strings).

Test specific queries:

> "What's phi's preferred error-handling pattern?"
> "Remind me of the CONTAINS_TOKEN pattern."
> "Who is Aokbab and what do they do?"

If Claude confidently answers based on the merged content, the merge is working. If Claude says "I don't have that information" on something phi knows should be there, find it in the verbatim copies.

---

## 9. Archive (rename, don't delete) the sources

Only after loss-check AND functional test pass:

```bash
ARCHIVE=~/migration-source/memory-audit/archived-originals-$(date +%Y-%m-%d)
mkdir -p "$ARCHIVE"

# Build FILES-TO-ARCHIVE.txt manually from the content-map:
# Include only files whose content is fully captured in the new structure
# (or intentionally ARCHIVE-ONLY). PROJECT-tagged files stay in place.

while IFS= read -r f; do
  [ -f "$f" ] || continue
  safe=$(echo "$f" | sed 's|/|--|g' | sed 's|^--||')
  mv "$f" "$ARCHIVE/$safe"
  echo "archived: $f → $ARCHIVE/$safe"
done < ~/migration-source/memory-audit/FILES-TO-ARCHIVE.txt
```

Files tagged `PROJECT:` stay in place, untouched.

---

## 10. Final audit report

```bash
AUDIT=~/migration-source/memory-audit
{
  echo "# Memory merge final report — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo
  echo "## Sources"
  cat "$AUDIT/snapshot.tsv"
  echo
  echo "## Target: ~/.claude/CLAUDE.md"
  wc -l ~/.claude/CLAUDE.md
  echo
  echo "## Target: memory modules"
  wc -l ~/.claude/memory/*.md
  echo
  echo "## Loss-check report"
  cat "$AUDIT/loss-check-report.txt"
  echo
  echo "## Verbatim copies retained at"
  ls "$AUDIT"/verbatim--*
  echo
  echo "## Archived originals at"
  ls "$AUDIT"/archived-originals-*/
} > "$AUDIT/FINAL-REPORT.md"

cat "$AUDIT/FINAL-REPORT.md"
```

---

## 11. Report back to phi

- Inventory count (how many source files)
- Content-map completeness (every section tagged, no UNCLEAR remaining)
- Loss-check coverage percentages per source
- Any content flagged UNCLEAR that phi decided on
- Modules created and their line counts
- Main CLAUDE.md line count (target: <100)
- Confirmation that verbatim copies + archive exist for 30-day safety

---

## Rollback

```bash
# Restore original main CLAUDE.md
mv ~/.claude/CLAUDE.md.pre-merge.bak ~/.claude/CLAUDE.md

# Remove new module folder
rm -rf ~/.claude/memory

# Restore archived sources to their original paths:
# Read FILES-TO-ARCHIVE.txt and reverse the mv operations from step 9
# (Archive folder still contains everything; decode filenames back to paths)
```

Verbatim copies in `~/migration-source/memory-audit/verbatim--*` remain untouched through any rollback. Those are the ultimate safety net.

---

**Next guide:** `03-backup-scripts.md` — set up daily automated backups before we start pushing anything to git.
