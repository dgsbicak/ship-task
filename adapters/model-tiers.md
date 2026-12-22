# Capability Tier Mapping

`ship-task` uses abstract **capability tiers** (`reasoning`, `standard`, `inherit`) inside its
canonical skill and role playbooks so the core workflow stays vendor-neutral.

| Abstract Tier | Used By | Purpose |
|---|---|---|
| `reasoning` | `plan-reviewer`, `implementer` (when `Difficulty: hard`) | High-leverage architectural review, subtle concurrency/locking, large-table migrations, cross-system contracts |
| `standard` | `implementer` (`Difficulty: standard`), `code-reviewer` | Focused implementation, unit/integration tests, lens-guided diff review |
| `inherit` | Any role when host does not expose per-subagent model selection | Uses the active session's model |

## Platform Mapping Examples

| Platform | `reasoning` | `standard` | Notes |
|---|---|---|---|
| **Claude Code** | `opus` (`effort: high`) | `sonnet` (`effort: high` for implementer, `medium` for code-reviewer) | Pre-wired in `adapters/claude-code/agents/*.md` |
| **Google Antigravity** | `pro` | `inherit` (or `flash` for fast sweeps) | Passed via `invoke_subagent(..., Model="pro" | "inherit")` |
| **OpenAI Codex** | High-reasoning model (e.g. `o3` / `gpt-5` high) | Default coding model | Configured per session or subagent profile |
| **Cursor / OpenCode / Gemini CLI** | Strongest available reasoning model | Balanced default coding model | Falls back to `inherit` if per-subagent override is unavailable |
| **Local LLMs** | Largest available reasoning model | Primary coder model | Inherit when running a single local endpoint |
