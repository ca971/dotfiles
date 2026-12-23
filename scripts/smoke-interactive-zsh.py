#!/usr/bin/env python3
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/smoke-interactive-zsh.py
# @description Start zsh interactively inside a pseudo-terminal and check that
#              it exits 0 with no stderr and prints a marker. Catches config
#              regressions that file-only checks cannot see.
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         docs/SHELLS.md, justfile, tests/shells.bats
# ═══════════════════════════════════════════════════════════════════════════

"""Smoke-test an interactive zsh startup in a pseudo-terminal."""

from __future__ import annotations

import argparse
import os
import pty
import select
import subprocess
import sys
import tempfile
import time

MARKER = "DOTFILES_SMOKE_OK"


def _drain(master: int, timeout: float) -> bytes:
    ready, _, _ = select.select([master], [], [], timeout)
    if not ready:
        return b""
    try:
        return os.read(master, 4096)
    except OSError:
        return b""


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--shell", default="zsh", help="shell to start (default: zsh)")
    parser.add_argument(
        "--timeout", type=float, default=15.0, help="seconds to wait for exit"
    )
    parser.add_argument("--term", default="xterm-256color", help="TERM value to use")
    args = parser.parse_args()

    environment = os.environ.copy()
    environment["TERM"] = args.term
    command = [args.shell, "-i", "-c", f"print -r -- {MARKER}; exit 0"]

    output = b""
    # stderr goes to a file rather than a pipe: background jobs started by the
    # shell can keep a pipe open and block a read after the shell has exited.
    with tempfile.TemporaryFile() as error_file:
        master, slave = pty.openpty()
        try:
            process = subprocess.Popen(
                command,
                stdin=slave,
                stdout=slave,
                stderr=error_file,
                env=environment,
                close_fds=True,
            )
        finally:
            os.close(slave)

        answered_compinit = False
        try:
            deadline = time.monotonic() + args.timeout
            while process.poll() is None and time.monotonic() < deadline:
                chunk = _drain(master, 0.1)
                if chunk:
                    output += chunk
                    # CI temporary homes live under a world-writable /tmp and
                    # compinit may ask about insecure fpath directories. Answer
                    # "yes" so the smoke can continue instead of hanging.
                    if not answered_compinit and b"Ignore insecure" in output:
                        try:
                            os.write(master, b"y")
                        except OSError:
                            pass
                        answered_compinit = True
            while True:
                chunk = _drain(master, 0)
                if not chunk:
                    break
                output += chunk
        finally:
            os.close(master)

        timed_out = process.poll() is None
        if timed_out:
            process.kill()
            process.wait()
        returncode = process.returncode

        error_file.seek(0)
        stderr = error_file.read()

    problems = []
    if timed_out:
        problems.append("timed out")
    if returncode != 0:
        problems.append(f"exit status {returncode}")
    if stderr.strip():
        problems.append("stderr: " + stderr.decode(errors="replace").strip()[:500])
    if MARKER.encode() not in output:
        problems.append("marker not printed")

    if problems:
        print("interactive zsh smoke: FAILED: " + "; ".join(problems), file=sys.stderr)
        tail = output[-800:].decode(errors="replace").strip()
        if tail:
            print("pty output tail: " + tail, file=sys.stderr)
        return 1
    print("interactive zsh smoke: OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
