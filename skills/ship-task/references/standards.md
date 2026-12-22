# Standards

The bar every change in a ship-task run is written to and reviewed against. The implementer writes to
all of it. A reviewer checks one or more **lenses**: the sections its brief names. The repo's own rules
(`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, repo skills, and the repo profile in `repo.md`) win wherever
they are more specific.

## Lenses

| Lens | Plan stage | Code stage | Runs when the plan or diff |
|---|---|---|---|
| `requirements` | yes | no (covered by `spec`) | always |
| `reuse` | yes | no (covered by `standards`) | always |
| `architecture` | yes | no | adds a module, service or class, changes code other modules call, adds a special case to existing code, or touches more than one module |
| `design` | no | yes | always |
| `spec` | no | yes | always |
| `standards` | no | yes | always |
| `data` | yes | yes | adds or changes a model, migration, query, transaction or lock |
| `security` | yes | yes | adds or changes an entry point, authentication or permissions, personal data, money movement, or a call to an external service |
| `resilience` | yes | yes | changes a contract another system or an older client depends on, a migration, a background job, an external call, or money/critical state |

A profile's **Lenses** section can make a lens run on every task in its repo, add triggers, and add
checks to a lens.

## requirements

The plan covers the whole task, and only the task.

- Every requirement in `task.md` maps to a part of the plan: the user's own words, each acceptance
  criterion, each linked source and its comments.
- Every entry point that reaches the changed behaviour is named: API, admin/UI, background job, CLI
  command, event handler, other callers.
- Records created before the change, and work in flight when it deploys, have a stated outcome.
- The cases the task implies are decided: empty, zero, maximum, repeated, concurrent, cancelled or
  reversed, and a caller without permission.
- An ambiguity is an open question for the user. An assumption is written down as one.
- Each part of the plan traces back to a requirement.

## reuse

Build on what the codebase already has.

- Each new helper, service, client, validator, enum or query was searched for first, and the plan names
  what it reuses.
- New code follows the convention of the module around it: layering, naming, error handling, test layout.
- An existing piece that almost fits is extended or refactored. When the convention itself is the
  problem, the plan says so and proposes the change as a decision, in its own ticket.
- A helper with one caller lives beside that caller. It moves to a shared module when a second caller
  appears, and to the place the repo keeps shared code.

## architecture

The shape the codebase should have, beyond this ticket. Where `reuse` fits the plan to the code as it
is, this lens asks whether the code as it is deserves to be fitted to.

- Start from the ideal: how this would be built if it were designed today. Name the gap between that
  and the plan.
- The plan treats the cause. Where it works around a structural problem (logic in the wrong module, one
  rule kept in several places, a module whose callers must know its internals), name the problem and
  what fixing it takes.
- A refactor that makes the change easy comes first, as its own ticket: make the change easy, then make
  the easy change.
- Look past the touched files: sibling features built on the same pattern, and the next change this one
  makes likely.
- The plan moves the code toward the repo's stated direction (its target structure, its migrations in
  progress).
- Every proposal is a **Decision** with options: the minimal change, a prefactor then the change, a
  larger redesign. Give each its blast radius (modules, callers, tests and data it touches) and
  recommend one. The ideal is the reference; the user chooses how far to go on this task.

## design

Code a teammate reads once and changes safely.

- Names say what a thing does or holds. A function does one thing, and its flow reads top to bottom.
- The simplest design that meets the spec (YAGNI): parameters, hooks and layers exist for needs the spec
  has today.
- Each rule lives in one place (DRY). Extract shared code when two pieces are the same for the same
  reason; two pieces that only look alike stay apart.
- A design pattern is used where it removes branching or duplication that exists now.
- A refactor is its own ticket or commit, ahead of the behaviour change it enables.
- The diff holds what the ticket needs.
- Tests prove behaviour: each fails when the behaviour breaks, asserts outcomes (return values, stored
  state, messages to the user) through the public interface, and covers the failure paths and edge cases
  the spec names.
- Comments explain why.
- Smells in the diff, as judgement calls: Feature Envy, Shotgun Surgery, Message Chains, Middle Man,
  Primitive Obsession. The repo's own rules win where they endorse the pattern.

## spec

The code does what the spec and the task asked, and only that.

- Every requirement and acceptance criterion in the spec and `task.md` is implemented, and the diff
  shows where. A missing or partial one is a finding.
- Behaviour in the diff that nobody asked for (scope creep) is a finding.
- Code that looks like it implements a requirement but does something else for a case the task names
  (empty, repeated, cancelled, no permission, records from before the change) is a finding.
- Each entry point the plan named reaches the changed behaviour.

## standards

The repo's own rules, as written down.

- The code follows every rule in the profile's standards sources (repo instruction files such as
  `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, and the repo skills the profile lists). Cite the file and the
  rule for each violation.
- New code follows the convention of the module around it: layering, naming, error handling, test layout.
- Shared code lives where the repo keeps it, and a new helper was not written where one already exists.
- Anything lint, format or type tooling enforces is left out. A documented rule is a finding; a judgement
  call is a `should-fix` at most.

## data

Efficient queries, short transactions, safe schema changes.

- Queries: one query for a set, never one per item. Fetch the rows and columns the code uses. Filter,
  aggregate and check existence in the database. Bulk operations for bulk writes; batches or a cursor
  for large sets.
- The number of queries on each changed path is known and does not grow with the data, and a test pins
  it where the repo's tooling allows.
- Transactions are as short as correctness allows. Network calls and slow work happen outside them.
  Effects that leave the database (messages, jobs, webhooks) fire after commit.
- A lock is taken where a named race exists, as the narrowest lock that closes it. Code paths that lock
  several rows take them in the same order, so they cannot deadlock. Where waiting is the wrong
  behaviour, the lock skips or fails fast.
- An index is added for a named query on a large or hot table, after checking that no existing index
  serves it and that the extra write cost is worth it.
- A schema change on a large table avoids long locks and rewrites: nullable column first, backfill in
  resumable batches, index built without blocking writes.
- In application code: no repeated work inside loops, data structures that fit the access pattern,
  streaming for large data. An efficiency claim rests on query counts or complexity.

## security

- Every entry point authenticates the caller and authorises the action on this object: ownership, not
  only access to the endpoint.
- Input is validated at the boundary before it reaches the logic. Queries, shell commands and templates
  are built with parameters.
- Personal and financial data is collected only as needed, masked in output, and absent from logs, error
  messages, URLs and metrics. A new field holding it joins the repo's anonymisation and retention flows.
- Secrets come from configuration.
- A request that moves money or changes critical state cannot be replayed or forged, and its amounts or
  invariants are validated on the server.
- Outbound calls verify TLS, have timeouts, and go to addresses the caller cannot choose.
- Error responses carry a code and a safe message.
- A new endpoint starts from the repo's strictest default permission.

## resilience

Safe to deploy, safe to retry, possible to diagnose.

- Rollout: old and new code run side by side during a deploy. Migrations work with the previous
  release's code. Contracts (API fields, message payloads, enum values) change by adding; older clients
  keep working; removal is a later step.
- Rollback: reverting the code leaves the data usable.
- Retries: a handler, job or callback may run twice and gives the same result. A partial failure leaves
  a state that a retry completes or that is visibly failed.
- External calls have a timeout, a bounded retry, and a defined behaviour when the provider is slow or
  down.
- Financial or exact numeric state: exact decimal/integer minor-unit types, a stated rounding rule, each
  amount recorded once, and state transitions guarded against concurrent runs.
- A failure leaves a log line with the IDs needed to trace it, and metric labels stay bounded.
- Documents that describe the behaviour (API docs, repo skills, runbooks) change with it.
