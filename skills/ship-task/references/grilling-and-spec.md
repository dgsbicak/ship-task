# Grilling, Specification, and Ticket Breakdown

Self-contained templates and decision protocols for Step 4 of `ship-task`.

---

## 1. Decision Grilling Protocol

Grilling resolves genuine business, scope, and architectural trade-offs before any code is written. Because the plan reviewer already fixed codebase facts silently, **never ask the user questions the code can answer**.

### Rules
- **Lead with recommendations:** For each decision, state the question concisely, cite relevant `file:line` evidence, list concrete options (including blast radius for `architecture` proposals), and highlight your recommended option with why.
- **Batch cleanly:** Group related questions into compact rounds (typically 3–6 questions per round) so the user can answer in one reply. Put any direct questions from the user's original prompt first.
- **Cover the decision frontier:**
  - Module/service ownership and where logic lives
  - Error cases, error codes, and failure behaviour
  - Data/schema changes, backfills, and existing/in-flight records
  - Side effects (notifications, background jobs, webhooks, caches) and transaction timing
  - Every entry point reached (API, UI/admin, CLI, workers, events)
  - Explicit invariants (what must **not** change)
  - Any topics listed in the repo profile's `Planning` section
  - In **extend mode**: how new work integrates with existing PR/MR commits, tests, and description
- **Record every settled choice immediately:** Write one short ADR per meaningful decision in `<SCRATCH>/overview/decisions/NNN-<slug>.md` (see `workspace-layout.md`).
- **Never guess on external unknowns:** If the user cannot settle an ambiguity (for example waiting on product/stakeholder input), record it as an open question in `<SCRATCH>/checklist.md` so it surfaces in the PR/MR description.
- **Stop as soon as the decision frontier is empty:** Move directly to writing `<SPEC>` and tickets.

---

## 2. Specification Template (`<SPEC>`)

Write `<SCRATCH>/spec.md` (or `<SCRATCH>/spec-<feature-slug>.md` when extending an existing task folder that already holds a spec):

```markdown
# Spec: <Task Title>

- **Task ID:** <ID>
- **Mode:** New PR/MR | Extend (<PR/MR link>, base SHA `<START>`)
- **Sources:** <links or "user description">

## Problem
<2-4 sentences describing the user problem and goal.>

## Scope
### In scope
- <concrete deliverable>

### Out of scope / Non-goals
- <explicit boundary or deferred work>

## Implementation Decisions
- <decision summary> (ADR: `overview/decisions/001-<slug>.md`; repo rule: `<file>`)

## Entry Points & Behaviour
- **<entry point>:** <expected input, behaviour, output, permissions, errors>

## Data, Migrations & Rollout
- **Schema / Ordered files:** <changes, compatibility with previous release, backfill plan, or "None">
- **Existing / in-flight records:** <stated outcome>
- **Side effects:** <jobs/events/webhooks and when they fire relative to commit>

## Edge Cases & Invariants
- <empty, zero, max, duplicate, concurrent, cancelled, unauthorized cases>
- **Must not change:** <explicit invariants>

## Further Notes & Risks
- <Risks carried forward from plan review and how tests/checks cover them>
```

---

## 3. Ticket Breakdown Template (`<SCRATCH>/issues/NN-slug.md`)

Break the spec into small, vertical, independently testable tickets (a single ticket is fine for small tasks). Each ticket must be buildable by an `implementer` in an isolated worktree using only the ticket, `<SPEC>`, `<SCRATCH>/task.md`, ADRs, and `<SCRATCH>/repo.md`.

```markdown
# <NN>: <Ticket Title>

- **Status:** ready
- **Blocked by:** none
- **Ordered files:** none
- **Difficulty:** standard

## Goal
<1-3 sentences stating what works after this ticket merges.>

## Context & Reuse
- **Spec sections:** <relevant headings in spec.md>
- **Decisions:** <exact ADR filenames this ticket depends on, or "none">
- **Target files to edit/create:** <exact paths discovered in Step 4>
- **Existing code to build on:** <`path/file.ext:line` symbols/patterns to reuse so the implementer does not re-search from scratch>
- **Test files:** <exact existing test file(s) to update or mirror>

## Scope
- <concrete change 1>
- <concrete change 2>

## Acceptance Criteria
- [ ] <observable behaviour + edge case, verifiable by a test or stated check>
- [ ] <observable behaviour + edge case>

## Verification
- <specific test files/modules to write or update>
- <profile lint/type/schema checks>
```

### Required Metadata Rules
- **`Status:`** starts as `ready`; becomes `done` only after merge and ordered-file clash verification in Step 5.
- **`Blocked by:`** `none` or comma-separated ticket numbers (e.g. `01, 02`).
  - Always place an accepted pre-refactor ticket ahead of the behaviour tickets it enables.
  - **Ordered-file rule:** Never allow two concurrent tickets to create sequential files (database migrations, numbered changelogs) in the same app/directory—add a blocking edge so one finishes and merges before the other starts.
- **`Ordered files:`** `none` or the exact app/module path(s) where the ticket creates sequential files.
- **`Difficulty:`** `standard` or `hard`. Mark `hard` when the ticket changes locking or transaction boundaries, financial/exact-decimal state, a migration on a large/hot table, or a cross-system contract.

---

## 4. Plan Approval Summary Format (Step 4.8)

Present this concise summary to the user and wait for explicit approval:

1. **Problem & solution** (3–5 lines).
2. **Ticket breakdown table:**

   | # | Title | Blocked by | Delivers | Ordered files | Difficulty |
   |---|---|---|---|---|---|
   | 01 | ... | none | ... | none | standard |

   Follow the table with the three breakdown review prompts:
   - *Granularity:* Are any tickets too large or too fine-grained?
   - *Dependencies:* Are the `Blocked by` edges and ordered-file sequences right?
   - *Merge or split:* Should any tickets be combined, split, or re-scoped?
3. **Build dispatch plan:** state whether Step 5 will run **1 implementer sequentially in the integration worktree** (default for modest/cohesive scopes) or **parallel implementers in per-ticket worktrees** (only for large/independent modules or isolated `hard` tickets), with a 1-line reason.
4. **Facts corrected by design review** (1 line each).
5. **Open questions** remaining for the PR/MR (or `None`).
6. **Repo lessons applied** (1 line each, so the user can strike any that no longer hold).
7. **Auto-discovered repo profile** (only if no saved profile existed): base branch, branch name, environment, test/verify commands, PR/MR delivery method.
8. **Shared test resource warning** (1 line if tests use a lock on shared DBs/ports).
9. **Delivery action:** state whether Step 7 will open a **Draft PR/MR** (default) or ready PR/MR, or—in extend mode—the exact target branch for fast-forward push and the description section to append.
