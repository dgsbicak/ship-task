---
name: ship-info
description: "Shows a live configuration summary of ship-task's roles, capability tiers, lenses, triggers, and local state folder, read directly from the installed skill files. Use when the user asks about ship-task's roles, models, tiers, lenses, or local config, or runs /ship-info."
---

# Ship-task info

Print one live monospace tree summarizing how `ship-task` is configured right now. Always read the
installed files on disk—never answer from memory, because roles, tiers, adapters, and lenses can change.

## Steps

1. **Locate the `ship-task` skill directory:**
   - First check the sibling `../ship-task` folder next to this skill's directory (standard for both plugin bundles and `npx skills add` / `.agents/skills/` installs).
   - Optionally check if an enclosing plugin root exists two levels up (`../..` contains `plugin.json` or `.claude-plugin/plugin.json`) or if host-specific agent overrides are installed (for example `~/.claude/agents/*.md`). Never assume `../..` is a plugin root if those manifest files are absent.
2. **Read role definitions** in `<ship-task-dir>/references/roles/*.md`: extract each role name, its recommended capability tier (`reasoning`, `standard`, `inherit`), and its permissions. Only display a platform adapter's concrete model/effort overrides (such as `adapters/claude-code/agents/*.md`) when they actually apply to the **current host**; on other hosts, show only the canonical capability tiers (and optionally how they map to the current host's subagent model tiers).
3. **Read orchestration rules** in `<ship-task-dir>/SKILL.md`: note tier overrides (for example `**Difficulty:** hard` tickets promoted to `reasoning`), stage agent counts, PR/MR default state (Draft vs Ready), and diff split threshold.
4. **Read the lens table** in `<ship-task-dir>/references/standards.md`: extract every lens, its plan/code stage flags, and its trigger.
5. **Inspect local state** by running `python3 <ship-task-dir>/scripts/detect_env.py --no-init` (do not create directories during an info check).
6. **Render one clean fenced monospace tree** in run order, built strictly from what you read (the sketch below shows only the structure):

```text
ship-task run
├─ main session (orchestrator & planner)   [session]
│  └─ Steps 1–4 & 5–9: probe env, gather task, draft plan, grill decisions, write spec/tickets,
│     orchestrate worktrees, triage reviews, deliver Draft PR/MR, distill lessons
├─ Step 4 · plan stage                     plan-reviewer x1  [reasoning]
│  ├─ requirements                         always
│  ├─ reuse                                always
│  └─ <other plan lenses>                  if <trigger>
├─ Step 5 · build                          implementer       [standard] ([reasoning] if hard)
│  └─ default: x1 sequentially in integration worktree across ordered tickets (saves cold-start tokens)
│  └─ large/independent scope: x2–3 parallel in per-ticket worktrees (+1 per merge conflict)
└─ Step 6 · code stage
   ├─ core code-reviewer x1                [standard], always
   │  ├─ design
   │  ├─ spec
   │  └─ standards
   ├─ risk code-reviewer x0–1              [standard], if any trigger matches
   │  └─ <data / security / resilience>    if <trigger> (split per lens on >1,500-line diff)
   └─ fix pass x0–1                        [standard], reuses warm implementer if host supports it (else slim brief)

Typical cohesive run subagents: min <N> · max <N> (by tier: reasoning <a-b>, standard <c-d>)
Local home: <SHIP_TASK_HOME> (source: <env|config|default>)
Repo profile: <PROFILE_PATH> · Lessons: <LESSONS_PATH>
```

7. Below the fenced tree, add 1–2 lines flagging any anomalies found (missing role file, lens without an active stage, missing forge CLI, or uninitialized local home).

Do not edit any files unless the user explicitly asks to change a configuration.
