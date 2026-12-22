# ship-task

A cross-platform, zero-dependency **Agent Skill & Plugin** that takes a development task in any repository from your description (plus optional issue or PR/MR links) all the way to reviewed, verified code in a new PR/MR—or cleanly appended to one of your own open PRs/MRs.

Works across **Claude Code, Google Antigravity, Cursor, OpenAI Codex, Gemini CLI, GitHub Copilot, and OpenCode** from a single canonical skill core.

## Why `ship-task`?

- **Review before grilling:** A read-only `plan-reviewer` verifies your draft plan against the actual codebase *before* asking you anything. Factual mismatches are fixed silently; only genuine **Decisions** (with options, evidence, and blast radius) reach you.
- **9 trigger-gated lenses:** Always-on core lenses (`requirements`, `reuse`, `design`, `spec`, `standards`) plus trigger-gated `architecture`, `data`, `security`, and `resilience` lenses—each requiring concrete failure scenarios and an explicit `Covered` checklist so nothing gets skimmed.
- **Zero repo pollution & untouched checkout:** All work runs in git worktrees under `.ship-task-worktrees/` (excluded locally via `.git/info/exclude`). Specs, tickets, ADRs, review reports, and repo lessons live outside your repos in `~/.ship-task/`.
- **Token-efficient smart dispatch:** Tickets stay cleanly separated with per-ticket commits and pre-populated `file:line` anchors, while Step 5 runs **one warm `implementer` sequentially** in the integration worktree by default—fanning out to parallel per-ticket worktrees (with ordered-file serialization and `run_locked.py` test locking) only when scope size or independent modules warrant it.
- **Draft PR/MR by default & safe Extend Mode:** Opens a Draft PR/MR by default so teammates aren't pinged before you review, or appends fast-forward commits to your own open PR/MR after verifying ownership, open state, zero unpushed local commits, and unchanged remote `<START>` SHA—never force-pushing or rewriting history.
- **Compounding repo lessons:** Every run (including blocked runs) distills durable repo-specific pitfalls into a two-depth `INDEX.md` + `<group>.md` memory so later tasks never pay the same tax twice.
- **100% standalone & OS-portable:** Zero external plugin or MCP dependencies. Bundled Python 3 stdlib scripts (`detect_env.py`, `run_locked.py`) run natively on macOS, Linux, and Windows PowerShell. Optional IDE/LSP semantic navigation is used automatically when present and degrades cleanly to text search.

## Workflow Overview

```mermaid
flowchart LR
    subgraph P1["Part 1 · Plan (Interactive until approved)"]
        U1["1. Probe env & gather task<br/>(text + optional links)"]
        E["2–3. Repo profile<br/>& integration worktree"]
        D["4a. Draft plan<br/>(uses repo lessons)"]
        PR["4b. plan-reviewer ×1<br/>[reasoning · applicable lenses]"]
        FIX["4c. Auto-fix Facts"]
        G["4d. Grill Decisions only<br/>(record ADRs)"]
        ST["4e. Write Spec + Tickets<br/>& self-check DAG"]
        APP["4f. User Approval Gate"]
        U1 --> E --> D --> PR --> FIX --> G --> ST --> APP
    end

    subgraph P2["Part 2 · Build, Review, Deliver (Autonomous)"]
        W["5. Smart ticket dispatch<br/>1 warm implementer by default<br/>(or parallel worktrees for large scopes)"]
        V["6a. Verify build, lint & tests<br/>(run_locked.py for shared DBs)"]
        CR1["6b. core code-reviewer ×1<br/>design · spec · standards"]
        CR2["6b. risk code-reviewer ×0–1<br/>data · security · resilience<br/>(split per lens if >1,500 lines)"]
        T["6c. Triage findings →<br/>warm reuse / slim fix pass + re-verify"]
        DEL["7. Deliver Draft PR/MR<br/>(gh / glab / tea / git fallback)"]
        LES["8–9. Distill lessons<br/>& final report"]
        W --> V
        V --> CR1 & CR2
        CR1 & CR2 --> T --> DEL --> LES
    end

    APP --> W
```

## Installation

### Universal (`npx skills`)
Works with Claude Code, Antigravity, Cursor, Codex, Gemini CLI, GitHub Copilot, and OpenCode:
```bash
npx skills add dgsbicak/ship-task
```

### Zero-Node Installer (`install.sh`)
Clone this repository and install directly for your platform:
```bash
git clone https://github.com/dgsbicak/ship-task.git
cd ship-task

# Universal Agent Skills (~/.agents/skills)
./install.sh --target agents

# Platform-specific targets
./install.sh --target antigravity   # ~/.gemini/config/plugins/ship-task
./install.sh --target claude        # ~/.claude/skills + ~/.claude/agents
./install.sh --target cursor        # ~/.cursor/skills
./install.sh --target codex         # ~/.codex/skills
./install.sh --target gemini        # ~/.gemini/skills
./install.sh --target copilot       # ./.github/skills (with --scope project)
```
Add `--copy` to copy files instead of symlinking, `--scope project` to install into the current repo, or `--dry-run` to preview.

### Claude Code Plugin Marketplace
```text
/plugin marketplace add dgsbicak/ship-task
/plugin install ship-task@ship-task-marketplace
```

## Usage

`ship-task` is **deliberately invoked**—it won't hijack casual questions or quick 1–2 line edits.

- **Ship a new task:** Run `/ship-task <description or issue link>` (or say *"use ship-task to implement X"*).
- **Extend an open PR/MR:** Run `/ship-task` with your open PR/MR link and say *"add X to this PR"*—`ship-task` verifies ownership and remote SHA before pushing fast-forward commits and appending a summary section.
- **Inspect live configuration:** Run `/ship-info` to print the live role, tier, lens, and local state tree.

## Zero-Config Local State

On first run, `skills/ship-task/scripts/detect_env.py` automatically resolves and initializes your external state folder:

1. `$SHIP_TASK_HOME` environment variable (if set)
2. `"home"` pointer stored in `~/.config/ship-task/config.json` (`%APPDATA%\ship-task\config.json` on Windows)
3. Default `~/.ship-task/` (`tasks/`, `lessons/`, `repos/`), writing the pointer file automatically

No workflow files are ever written into your git repositories.

## Repo Profiles

When running in a new repository, `ship-task` auto-discovers build/lint/test commands, base branch, PR/MR templates, and local untracked files from your repo's docs and CI configs, and offers to save the profile to `~/.ship-task/repos/<REPO>.md` after delivery.

See sanitized examples in:
- `skills/ship-task/references/examples/python-django.md`
- `skills/ship-task/references/examples/typescript-node.md`

## Repository Layout

```text
ship-task/
├── plugin.json                         # Antigravity plugin manifest
├── .claude-plugin/                     # Claude Code plugin & marketplace manifests
├── adapters/
│   ├── model-tiers.md                  # Abstract tier -> platform model mapping
│   └── claude-code/agents/             # Thin Claude Code frontmatter wrappers
├── install.sh                          # Cross-platform installer
├── scripts/validate.sh                 # Automated integrity & leak validator
└── skills/
    ├── ship-task/
    │   ├── SKILL.md                    # Core 9-step orchestrator
    │   ├── references/
    │   │   ├── standards.md            # 9 review lenses & triggers
    │   │   ├── roles/                  # Tool-agnostic role playbooks
    │   │   ├── grilling-and-spec.md    # Decision interview, spec & ticket templates
    │   │   ├── workspace-layout.md     # External state, ADRs & lessons schema
    │   │   ├── profile-format.md       # Repo profile schema & auto-discovery
    │   │   ├── delivery.md             # Forge-agnostic PR/MR & extend mode
    │   │   └── examples/               # Sanitized stack profile examples
    │   └── scripts/
    │       ├── run_locked.py           # Cross-platform exclusive test lock (macOS/Linux/Windows)
    │       └── detect_env.py           # Environment probe & state bootstrapper
    └── ship-info/
        └── SKILL.md                    # Live configuration inspector
```

## License

MIT — see [LICENSE](LICENSE).
