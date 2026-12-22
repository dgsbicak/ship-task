# Repo Profile Format & Auto-Discovery

A repo profile separates **what is unique to one repository** from the universal workflow in `SKILL.md` and `standards.md`. Saved profiles live at `<SHIP_TASK_HOME>/repos/<REPO>.md`.

---

## Auto-Discovery Checklist (When No Profile Exists)

When `<SHIP_TASK_HOME>/repos/<REPO>.md` is missing, inspect these sources and draft `<SCRATCH>/repo.md` (citing where each fact came from):

1. **Repo instructions & skills:** `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`, `.cursor/rules/`, `README.md`, `CONTRIBUTING.md`, `.agents/skills/`, `.claude/skills/`, and any custom PR/MR command files.
2. **CI configuration:** `.github/workflows/`, `.gitlab-ci.yml`, `Makefile`, `Justfile`, `Taskfile.yml`, `Jenkinsfile` — extract the exact first-stage lint, format, type-check, build, and test commands.
3. **Package manager & toolchain:** `pyproject.toml` + `poetry.lock`/`uv.lock`, `package.json` + lockfile, `go.mod`, `Cargo.toml`, `pom.xml`/`build.gradle`.
4. **Branching & PR/MR conventions:**
   - Default base branch (`git symbolic-ref refs/remotes/origin/HEAD` plus recent merged PRs/MRs via `gh pr list --state merged` or `glab mr list --merged`).
   - Branch naming convention from recent branches.
   - PR/MR template (`.github/pull_request_template.md`, `.gitlab/merge_request_templates/`) and description language.
5. **Local untracked files & shared test resources:**
   - Run `git status --ignored --short` in the user's checkout to spot gitignored local configs (`.env`, `local_settings.py`, etc.) that a fresh worktree must symlink.
   - Check test configuration for shared local databases, Redis instances, fixed ports, or containers that require serialized test execution via `python3 scripts/run_locked.py`.

Do not interrupt the user to confirm the profile in Step 2; present a short summary with the plan in Step 4.8 and offer to save it to `<SHIP_TASK_HOME>/repos/<REPO>.md` in Step 9.

---

## Profile Sections

Include only the sections where the repo differs from `SKILL.md`'s defaults:

```markdown
# <REPO>

<1-2 sentence stack overview.>

## Identity
- Remote: <git remote URL>
- Forge: GitHub (`gh`) | GitLab (`glab`) | Gitea (`tea`) | other
- Project for `-R`: `<owner/repo>` (or `<group/subgroup/repo>`)
- Issue key pattern: <optional, e.g., `PROJ-123` or `#123`>

## Branches
- Base branch: `main` (`origin/main`)
- Branch name pattern: `<ID>` (or `feat/<ID>`, `<ID>-dev`, etc.)
- Collision rule: append `-2`, `-3`, ...
- Additional long-lived branches: <optional>

## Worktree setup
- Untracked files to symlink from `$MAIN`: <e.g., `.env`, `config/local.py`>
- Environment/toolchain resolution: <exact commands to locate interpreter/tools or install deps>
- Smoke check: <fast command proving the worktree can run code>

## Running tests
- Single file/module command: `<exact command>`
- Shared resources: <local DB/ports requiring `run_locked.py`, or "none">
- Clean-state rule: <e.g., flag to rebuild test DB when migrations change>
- Test conventions: <framework, assertions, mocking rules, coverage expectations>

## Planning
- Repo skills & docs to read before planning: <paths/names>
- Extra grilling topics: <architecture/domain questions every task in this repo should settle>

## Ordered files
- Type & location: <e.g., DB migrations per app/module, numbered SQL files>
- Creation command: `<exact generator command>`
- Clash check: `<exact command that detects multiple heads/leaves>`
- Clash resolution rule: <e.g., renumber and re-point dependency; never commit merge migrations>

## Verify
- Exact local commands matching CI's build-check stage (lint, format, type-check, schema/migration check, tests).

## Review
- Standards sources for the `standards` lens: <instruction files and repo skills>.

## Lenses
- Always-on extra lenses: <optional>
- Extra triggers & repo-specific checks per lens (`reuse`, `architecture`, `data`, `security`, `resilience`).

## Opening the PR/MR
- Default state: Draft (default) or Ready
- Repo PR/MR command (new PR/MR only; never used in extend mode): <optional path>
- Title format: `<KEY>: <summary>` or `<summary>`
- Template path & description language: <e.g., `.github/pull_request_template.md`, English>
- Extend mode notes: <any repo-specific push/description rules>

## Monorepo packages (optional)
For monorepos with multiple services or apps under one git root, keep one `<REPO>.md` profile and
list per-package overrides in a compact table:
- Package path (e.g. `services/api`, `apps/web`)
- Test & verify commands scoped to that package
- Separate lock name when packages share different DBs/ports (e.g. `<REPO>-api-tests` vs `none`)
- Ordered-file path per package (if any)

## After the PR/MR
- Manual follow-up steps or optional local commands the user runs after delivery (e.g., cherry-pick to release branch, deploy preview, CI watch).
```

See `references/examples/python-django.md` and `references/examples/typescript-node.md` for complete sanitized examples.
