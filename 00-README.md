# Migration guides — order of execution

Execute in strict order. Do not skip ahead.

| # | Guide | Machine | Est. time | Critical? |
|---|---|---|---|---|
| 01 | `01-consolidate-agents.md` | Mac | 30–45 min | Yes |
| 02 | `02-merge-memory.md` | Mac | 60–120 min | **CRITICAL — memory loss is unrecoverable** |
| 03 | `03-backup-scripts.md` | Mac (Windows part later) | 20 min | Yes |
| 04 | `04-github-setup.md` | Mac | 30 min | Yes |
| 05 | `05-windows-clone.md` | Windows | 30 min | Yes |
| 06 | `06-drive-deprecation.md` | Mac | 15 min + 30-day wait | Yes |
| 07 | `07-project-structure.md` | Both | 60–120 min | Yes |
| 08 | `08-new-project-function.md` | Both | 30 min | Optional but recommended |

## Universal safety rules

1. **Every guide has a "Pre-flight" section that takes a backup. Run it.**
2. **Every guide has a "Rollback" section. Read it before starting.**
3. **Every guide ends with "Report back to phi." Do that before starting the next guide.**
4. **If any verification step fails, STOP and report. Do not proceed.**
5. **`~/migration-source/` and `~/.claude.pre-migration-backup/` are kept for 30 days after Guide 06. Do not delete earlier.**

## Agent assignment

- **Aokbab** — Guides 01, 04, 05, 08 (code-heavy, repo ops)
- **Rin** — Guides 02, 03 (careful auditing, content preservation, script-writing)
- **Either** — Guides 06, 07

Phi makes the final call on assignment.

## Total estimate

~6–9 hours of active work, spread across multiple sessions. Do not do it all in one sitting. Natural pause points: after 02, after 05, after 07.
