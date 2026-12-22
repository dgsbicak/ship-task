# External Workspace & Lessons Layout

All workflow artifacts live **outside every git repository** so repos stay completely clean and nothing needs `.gitignore` changes.

---

## 1. Resolving `<SHIP_TASK_HOME>` (Zero-Config Bootstrap)

`scripts/detect_env.py` resolves `<SHIP_TASK_HOME>` in this order:

1. `SHIP_TASK_HOME` environment variable (if set and non-empty).
2. The `"home"` path stored in `~/.config/ship-task/config.json` (`%APPDATA%\ship-task\config.json` on Windows), if the pointer file exists.
3. Default: `~/.ship-task`.

On first run, `detect_env.py` creates:

```text
<SHIP_TASK_HOME>/
├── tasks/        # Per-task folders (<SCRATCH> = <SHIP_TASK_HOME>/tasks/<ID>)
├── lessons/      # Per-repo compounding lessons (<LESSONS> = <SHIP_TASK_HOME>/lessons/<REPO>)
└── repos/        # Saved repo profiles (<SHIP_TASK_HOME>/repos/<REPO>.md)
```

It also writes `~/.config/ship-task/config.json` (`{"home": "<resolved-absolute-path>"}`) if no pointer file exists yet, so every tool and session finds the exact same folder automatically. Users who want a different folder (for example a synced `~/Documents/ship-task` directory) can either set `SHIP_TASK_HOME` or edit `"home"` in `~/.config/ship-task/config.json`.

---

## 2. Task Folder Structure (`<SCRATCH>`)

`<SCRATCH>` is `<SHIP_TASK_HOME>/tasks/<ID>/` (always passed as an expanded absolute path in subagent briefs):

```text
<SHIP_TASK_HOME>/tasks/<ID>/
├── README.md                 # Task index, status line ("As of <branch> @ <sha>"), PR/MR link, file table
├── task.md                   # Verbatim user request + linked sources (no customer PII)
├── repo.md                   # Effective repo profile used for this run
├── plan-draft.md             # Draft plan reviewed before grilling
├── spec.md                   # Approved spec (extend mode adds spec-<feature-slug>.md if spec.md exists)
├── checklist.md              # Open questions + Done log
├── handoff.md                # Open questions and unfixed findings carried to PR/MR review
├── mr_description.md         # Final PR/MR description (or appended dated extend-mode sections)
├── overview/
│   └── decisions/
│       └── 001-<slug>.md     # Short ADRs recording each user decision from grilling
├── issues/
│   └── 01-<slug>.md          # One file per ticket in the task DAG
└── reviews/
    ├── plan.md               # Plan-reviewer report
    ├── change.diff           # Full diff reviewed in Step 6
    ├── code-core.md          # Core code-reviewer report (design, spec, standards)
    ├── code-risk.md          # Risk code-reviewer report (or code-<lens>.md when split)
    └── findings.md           # Orchestrator-verified findings handed to implementer
```

### `README.md` Template
```markdown
# <ID>: <Task Title>

- **Status:** planning | building | delivered | blocked
- **As of:** <branch> @ <sha>
- **PR/MR:** <link or "pending">

## Files
- `task.md` — request and sources
- `repo.md` — repo profile
- `plan-draft.md` — initial draft plan
- `spec.md` — approved specification
- `issues/` — ticket breakdown
- `overview/decisions/` — decision records (ADRs)
- `reviews/` — plan and code review reports
- `checklist.md` — open questions and done log
- `handoff.md` — items for human PR/MR review
```

### ADR Template (`overview/decisions/NNN-<slug>.md`)
```markdown
# ADR-NNN: <Decision Title>

- **Date:** YYYY-MM-DD
- **Context:** <the question or trade-off and cited file:line evidence>
- **Decision:** <option chosen by the user>
- **Consequences:** <impact on implementation, tests, or future work>
```

### Privacy Rule
Never write customer personal data (names, emails, phone numbers, national IDs, addresses, payment details) into `task.md`, `spec.md`, ADRs, reviews, or lessons. Keep opaque record IDs only.

---

## 3. Repo Lessons (`<LESSONS>`)

`<LESSONS>` is `<SHIP_TASK_HOME>/lessons/<REPO>/`—shared across all tasks in the same repository (whereas task-specific choices stay in `<SCRATCH>/overview/decisions/`). Until the first lesson is saved, the folder does not exist and `Lessons:` is omitted from briefs.

A **lesson** is a durable repo-specific rule that a later run would violate without being told, and that cannot already be learned from repo instruction files (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`), repo skills, the repo profile, or `<STANDARDS>`. Lessons can also record **false-positive review patterns** settled for this repo so reviewers stop flagging them.

### Two-Depth Progressive Disclosure Format
1. **`<LESSONS>/INDEX.md`** — every agent reads this whole, so keep strictly **one line per lesson** under its group heading:
   ```markdown
   ## data
   - Always use `select_for_update(skip_locked=True)` on worker queue claims. When: modifying background job claim queries.
   ```
2. **`<LESSONS>/<group>.md`** — agents open only the group files whose index line fits their work:
   ```markdown
   ## Always use `select_for_update(skip_locked=True)` on worker queue claims
   - **Why:** Plain row locks caused worker pool starvation under concurrent batch retries (TASK-42, 2026-05-12).
   - **Applies when:** Modifying background job claim queries.
   ```

### Grouping & Maintenance Rules
- **Valid groups:** a lens name (`requirements`, `reuse`, `architecture`, `design`, `spec`, `standards`, `data`, `security`, `resilience`), `testing`, `tooling` (environment, CI, local tools), or a specific area/module name (e.g. `billing`) when a lesson applies only there.
- Keep the index bullet text and `<group>.md` heading identical; update both together.
- If an existing lesson already covers a new incident, append the new `<ID>` and date to its `Why` rather than creating a duplicate.
- Delete any lesson found wrong, struck by the user in Step 4, or now documented in the repo's own files (removing its `INDEX.md` line too).
- **20-entry cap per group:** if a group exceeds 20 entries, merge overlapping lessons or split domain-specific ones into a dedicated area group.
