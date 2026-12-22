# Example Profile: TypeScript / Node Service

Sanitized reference profile showing how to configure a TypeScript + pnpm + Vitest/Prisma repository for `ship-task`. Copy to `<SHIP_TASK_HOME>/repos/<REPO>.md` and adapt for your project.

## Identity
- Forge: GitHub (`gh`)
- Project for `-R`: `acme/web-api`
- Issue key pattern: `#123` (GitHub Issues)

## Branches
- Base branch: `main` (`origin/main`)
- Branch name pattern: `feat/<ID>` (on collision: `feat/<ID>-2`)

## Worktree setup
```bash
MAIN=$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")
[ -e "$MAIN/.env.local" ] && ln -sfn "$MAIN/.env.local" .env.local
pnpm install --frozen-lockfile --prefer-offline
pnpm exec tsc --noEmit
```

## Running tests
- Unit tests (no shared state): `pnpm vitest run <path/to/file.test.ts>`
- Integration tests (shared local Postgres container): wrap with `run_locked.py`:
  `pnpm vitest run --config vitest.integration.config.ts <path>`

## Ordered files
- Database migrations under `prisma/migrations/`: create via `pnpm prisma migrate dev --create-only --name <slug>`.
- Clash check: verify migration timestamps are strictly monotonic relative to `origin/main`.
- Never edit an already-merged migration.

## Verify
- `pnpm lint`
- `pnpm typecheck`
- `pnpm build`
- `pnpm vitest run <touched test paths>`

## Lenses
- `reuse`: check `src/shared/` and `src/lib/` before introducing new utilities or schemas.
- `security`: validate all request inputs with Zod at route boundaries; verify tenant/user ownership on resource IDs.
- `resilience`: API response schemas and webhook payloads change additively only; outbound HTTP clients enforce timeouts and bounded retries.
