#!/usr/bin/env python3
"""Portable exclusive file-lock wrapper for serializing commands that share
external test resources (databases, fixed ports, containers) across worktrees.

Works natively on macOS, Linux (fcntl.flock), and Windows (msvcrt.locking).

Usage:
    python3 run_locked.py <lock-name> -- <command> [args...]
    python3 run_locked.py <lock-name> <command> [args...]
"""

import os
import re
import subprocess
import sys
import tempfile
import time


def acquire_lock(fh) -> None:
    if os.name == "nt":
        import msvcrt

        fh.seek(0)
        if os.fstat(fh.fileno()).st_size == 0:
            fh.write(b"0")
            fh.flush()
        fh.seek(0)
        while True:
            try:
                msvcrt.locking(fh.fileno(), msvcrt.LK_NBLCK, 1)
                return
            except OSError:
                time.sleep(0.2)
    else:
        import fcntl

        fcntl.flock(fh.fileno(), fcntl.LOCK_EX)


def main(argv: list[str]) -> int:
    if len(argv) < 3:
        sys.stderr.write(
            f"Usage: {os.path.basename(argv[0])} <lock-name> -- <command> [args...]\n"
        )
        return 2

    raw_name = argv[1]
    cmd = argv[2:]
    if cmd and cmd[0] == "--":
        cmd = cmd[1:]

    if not cmd:
        sys.stderr.write("Error: missing command after lock name\n")
        return 2

    safe_name = re.sub(r"[^A-Za-z0-9._-]+", "_", raw_name).strip("_") or "default"
    lock_path = os.path.join(tempfile.gettempdir(), f"ship-task-{safe_name}.lock")

    with open(lock_path, "a+b") as lock_file:
        acquire_lock(lock_file)
        return subprocess.call(cmd)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
