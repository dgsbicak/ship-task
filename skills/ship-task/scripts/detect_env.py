#!/usr/bin/env python3
"""Probes the local git repository, available forge CLIs, repo instruction docs,
and resolves/bootstraps SHIP_TASK_HOME (persisting a pointer in
~/.config/ship-task/config.json on first run).

Works natively on macOS, Linux, and Windows (Python 3.9+, stdlib only).

Usage:
    python3 detect_env.py [--no-init]
"""

import json
import os
import shutil
import subprocess
import sys
from pathlib import Path


def run_git(args: list[str]) -> tuple[int, str]:
    try:
        proc = subprocess.run(
            ["git", *args],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            check=False,
        )
        return proc.returncode, proc.stdout.strip()
    except OSError:
        return 1, ""


def config_path() -> Path:
    if os.name == "nt":
        base = os.environ.get("APPDATA") or str(Path.home() / ".config")
    else:
        base = os.environ.get("XDG_CONFIG_HOME") or str(Path.home() / ".config")
    return Path(base) / "ship-task" / "config.json"


def read_config_home(cfg_file: Path) -> str:
    if not cfg_file.is_file():
        return ""
    try:
        data = json.loads(cfg_file.read_text(encoding="utf-8"))
        val = data.get("home", "")
        if isinstance(val, str) and val.strip():
            return str(Path(val.strip()).expanduser())
    except Exception:
        pass
    return ""


def detect_forge(remote_url: str) -> str:
    low = remote_url.lower()
    if "github.com" in low:
        return "github"
    if "gitlab" in low:
        return "gitlab"
    if "gitea" in low or "codeberg.org" in low:
        return "gitea"
    return "other" if remote_url else "none"


def detect_default_base() -> str:
    rc, ref = run_git(["symbolic-ref", "--short", "refs/remotes/origin/HEAD"])
    if rc == 0 and ref:
        return ref[len("origin/") :] if ref.startswith("origin/") else ref

    for candidate in ("main", "master", "dev", "develop"):
        for full_ref in (f"refs/remotes/origin/{candidate}", f"refs/heads/{candidate}"):
            rc_check, _ = run_git(["show-ref", "--verify", "--quiet", full_ref])
            if rc_check == 0:
                return candidate
    return "unknown"


def main(argv: list[str]) -> int:
    no_init = False
    for arg in argv[1:]:
        if arg == "--no-init":
            no_init = True
        elif arg in ("-h", "--help"):
            print(f"Usage: {os.path.basename(argv[0])} [--no-init]")
            return 0
        else:
            sys.stderr.write(f"Unknown argument: {arg}\n")
            return 2

    cfg_file = config_path()
    env_home = os.environ.get("SHIP_TASK_HOME", "").strip()
    if env_home:
        resolved_home = Path(env_home).expanduser().resolve()
        home_source = "env"
    else:
        cfg_home = read_config_home(cfg_file)
        if cfg_home:
            resolved_home = Path(cfg_home).expanduser().resolve()
            home_source = "config"
        else:
            resolved_home = (Path.home() / ".ship-task").resolve()
            home_source = "default"

    bootstrapped = "no"
    if not no_init:
        subdirs = [resolved_home / d for d in ("tasks", "lessons", "repos")]
        if any(not d.is_dir() for d in subdirs):
            for d in subdirs:
                d.mkdir(parents=True, exist_ok=True)
            bootstrapped = "yes"
        if not cfg_file.is_file():
            cfg_file.parent.mkdir(parents=True, exist_ok=True)
            cfg_file.write_text(
                json.dumps({"home": str(resolved_home)}, indent=2) + "\n",
                encoding="utf-8",
            )

    rc_root, git_root = run_git(["rev-parse", "--show-toplevel"])
    if rc_root == 0 and git_root:
        root_path = Path(git_root)
        _, current_branch = run_git(["rev-parse", "--abbrev-ref", "HEAD"])
        current_branch = current_branch or "unknown"
        rc_rem, remote_url = run_git(["remote", "get-url", "origin"])
        remote_url = remote_url if rc_rem == 0 else ""

        if remote_url:
            tail = remote_url.rstrip("/").rsplit("/", 1)[-1].rsplit(":", 1)[-1]
            repo = tail[:-4] if tail.endswith(".git") else tail
        else:
            repo = root_path.name

        default_base = detect_default_base()
        forge = detect_forge(remote_url)

        profile_candidate = resolved_home / "repos" / f"{repo}.md"
        profile_path = str(profile_candidate) if profile_candidate.is_file() else "none"

        lessons_index = resolved_home / "lessons" / repo / "INDEX.md"
        lessons_path = str(lessons_index.parent) if lessons_index.is_file() else "none"

        doc_candidates = [
            "AGENTS.md",
            "CLAUDE.md",
            "GEMINI.md",
            ".github/copilot-instructions.md",
            ".cursor/rules",
            ".agents/skills",
            ".claude/skills",
            "README.md",
            "CONTRIBUTING.md",
        ]
        found_docs = [rel for rel in doc_candidates if (root_path / rel).exists()]
        repo_docs = ",".join(found_docs) if found_docs else "none"
    else:
        git_root = "none"
        current_branch = "none"
        remote_url = ""
        repo = "none"
        default_base = "none"
        forge = "none"
        profile_path = "none"
        lessons_path = "none"
        repo_docs = "none"

    def has_cmd(name: str) -> str:
        return "yes" if shutil.which(name) else "no"

    output = {
        "SHIP_TASK_HOME": str(resolved_home),
        "SHIP_TASK_HOME_SOURCE": home_source,
        "SHIP_TASK_CONFIG": str(cfg_file),
        "BOOTSTRAPPED": bootstrapped,
        "GIT_ROOT": git_root,
        "REPO": repo,
        "REMOTE_URL": remote_url or "none",
        "FORGE": forge,
        "DEFAULT_BASE": default_base,
        "CURRENT_BRANCH": current_branch,
        "CLI_GH": has_cmd("gh"),
        "CLI_GLAB": has_cmd("glab"),
        "CLI_TEA": has_cmd("tea"),
        "PROFILE_PATH": profile_path,
        "LESSONS_PATH": lessons_path,
        "REPO_DOCS": repo_docs,
    }
    for k, v in output.items():
        print(f"{k}={v}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
