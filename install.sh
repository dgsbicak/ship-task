#!/usr/bin/env bash
# Cross-platform installer for ship-task skills and plugin adapters.
#
# Usage:
#   ./install.sh --target <agents|antigravity|claude|cursor|codex|gemini|copilot> [--scope user|project] [--copy] [--dry-run]
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="agents"
SCOPE="user"
MODE="symlink"
DRY_RUN=0

usage() {
  cat <<EOF
Usage: $(basename "$0") [options]

Options:
  --target <name>   Install target:
                      agents       Universal Agent Skills (~/.agents/skills or ./.agents/skills) [default]
                      antigravity  Antigravity plugin (~/.gemini/config/plugins/ship-task)
                      claude       Claude Code skills + agent adapters (~/.claude/skills + ~/.claude/agents)
                      cursor       Cursor skills (~/.cursor/skills or ./.cursor/skills)
                      codex        OpenAI Codex skills (~/.codex/skills or ./.agents/skills)
                      gemini       Gemini CLI skills (~/.gemini/skills or ./.gemini/skills)
                      copilot      GitHub Copilot skills (./.github/skills or ~/.copilot/skills)
  --scope <scope>   user (default) or project (current working directory)
  --copy            Copy files instead of creating symlinks
  --dry-run         Print planned operations without modifying disk
  -h, --help        Show this help message
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --target) TARGET="${2:-}"; shift 2 ;;
    --scope)  SCOPE="${2:-}"; shift 2 ;;
    --copy)   MODE="copy"; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

case "$SCOPE" in
  user|project) ;;
  *) echo "Error: --scope must be 'user' or 'project'" >&2; exit 2 ;;
esac

install_item() {
  local src="$1"
  local dst="$2"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[dry-run] ${MODE}: ${src} -> ${dst}"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  rm -rf "$dst"
  if [ "$MODE" = "symlink" ]; then
    ln -s "$src" "$dst"
  else
    cp -R "$src" "$dst"
  fi
  echo "Installed (${MODE}): ${dst} <- ${src}"
}

install_skills_into() {
  local dest_dir="$1"
  install_item "${REPO_ROOT}/skills/ship-task" "${dest_dir}/ship-task"
  install_item "${REPO_ROOT}/skills/ship-info" "${dest_dir}/ship-info"
}

case "$TARGET" in
  agents)
    if [ "$SCOPE" = "user" ]; then
      install_skills_into "${HOME}/.agents/skills"
    else
      install_skills_into "${PWD}/.agents/skills"
    fi
    ;;
  antigravity)
    if [ "$SCOPE" = "user" ]; then
      install_item "${REPO_ROOT}" "${HOME}/.gemini/config/plugins/ship-task"
    else
      install_item "${REPO_ROOT}" "${PWD}/.agents/plugins/ship-task"
    fi
    ;;
  claude)
    if [ "$SCOPE" = "user" ]; then
      base="${HOME}/.claude"
    else
      base="${PWD}/.claude"
    fi
    install_skills_into "${base}/skills"
    for agent_file in "${REPO_ROOT}"/adapters/claude-code/agents/*.md; do
      install_item "$agent_file" "${base}/agents/$(basename "$agent_file")"
    done
    ;;
  cursor)
    if [ "$SCOPE" = "user" ]; then
      install_skills_into "${HOME}/.cursor/skills"
    else
      install_skills_into "${PWD}/.cursor/skills"
    fi
    ;;
  codex)
    if [ "$SCOPE" = "user" ]; then
      install_skills_into "${HOME}/.codex/skills"
    else
      install_skills_into "${PWD}/.agents/skills"
    fi
    ;;
  gemini)
    if [ "$SCOPE" = "user" ]; then
      install_skills_into "${HOME}/.gemini/skills"
    else
      install_skills_into "${PWD}/.gemini/skills"
    fi
    ;;
  copilot)
    if [ "$SCOPE" = "user" ]; then
      install_skills_into "${HOME}/.copilot/skills"
    else
      install_skills_into "${PWD}/.github/skills"
    fi
    ;;
  *)
    echo "Error: unknown --target '${TARGET}'" >&2
    usage >&2
    exit 2
    ;;
esac
