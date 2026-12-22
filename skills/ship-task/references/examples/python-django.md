# Example Profile: Python / Django Monolith

Sanitized reference profile showing how to configure a Django + PostgreSQL + Poetry repository for `ship-task`. Copy to `<SHIP_TASK_HOME>/repos/<REPO>.md` and adapt for your project.

## Identity
- Forge: GitHub (`gh`)
- Project for `-R`: `acme/backend`
- Issue key pattern: `ENG-1234`

## Branches
- Base branch: `main` (`origin/main`)
- Branch name pattern: `<ID>` (on collision: `<ID>-2`, `<ID>-3`)

## Worktree setup
A fresh worktree lacks gitignored local settings and must reuse the main checkout's Poetry environment:

```bash
MAIN=$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")
[ -e "$MAIN/app/settings/local.py" ] && ln -sfn "$MAIN/app/settings/local.py" app/settings/local.py
PY=$(cd "$MAIN" && poetry env info --executable)
"$PY" -c 'import django; print(django.get_version())'
```

- Always invoke `"$PY"` and `"$(dirname "$PY")/ruff"` directly rather than `poetry run` inside a worktree.

## Running tests
- Command (wrapped with `python3 scripts/run_locked.py`):
  `"$PY" manage.py test <dotted.module.path> --buffer <db-flag>`
- Shared resources: local PostgreSQL test databases (`test_app`) are shared across worktrees; always run tests through `run_locked.py`.
- `<db-flag>`: `--keepdb` when `git diff --name-only origin/main...HEAD -- '*/migrations/*.py'` is empty; `--noinput` otherwise so schema changes never pollute kept test DBs.
- Conventions: subclass `django.test.TestCase` (or `SimpleTestCase` / `TransactionTestCase`), structure tests as `# Given / # When / # Then`, mock external HTTP calls at the client boundary.

## Ordered files
- Django migrations per app: create only via `"$PY" manage.py makemigrations <app>`.
- Clash check: `"$PY" manage.py makemigrations --check --dry-run`.
- On a clash: never commit a merge migration (`makemigrations --merge`). Renumber the new migration to follow the latest leaf, update `dependencies`, verify unchanged SQL via `"$PY" manage.py sqlmigrate <app> <name>`, and commit.
- Never modify a migration already on `<BASE>`.

## Verify
- `"$(dirname "$PY")/ruff" check` and `ruff format --check` on changed Python files
- `"$PY" manage.py check`
- `"$PY" manage.py makemigrations --check --dry-run`
- Touched app tests via `run_locked.py`

## Lenses
- `reuse`: search `libs/` and `apps/common/` before adding helpers, clients, or validators.
- `security`: new endpoints start with authenticated owner-checked permissions; PII fields join the repo's anonymization command.
- `data`: check query counts (`assertNumQueries`) on changed list/detail paths; keep external calls outside `transaction.atomic()`.
