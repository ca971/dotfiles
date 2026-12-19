#!/usr/bin/env python3
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/measure-zsh-startup.py
# @description Measure interactive zsh startup time in an isolated XDG state
#              and cache, without touching the live history or cache.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         justfile, home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

"""Benchmark the deployed zsh configuration and enforce a startup budget."""

from __future__ import annotations

import argparse
import os
import statistics
import subprocess
import tempfile
import time
from pathlib import Path

DEFAULT_RUNS = 5
DEFAULT_BUDGET_MS = 300.0


def run_shell(environment: dict[str, str]) -> tuple[float, int]:
    started = time.perf_counter()
    result = subprocess.run(
        ["zsh", "-i", "-c", "exit"],
        env=environment,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    elapsed = (time.perf_counter() - started) * 1000
    return elapsed, result.returncode


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--runs",
        type=int,
        default=DEFAULT_RUNS,
        help=f"measured runs after one warm-up (default: {DEFAULT_RUNS})",
    )
    parser.add_argument(
        "--budget-ms",
        type=float,
        default=float(os.environ.get("STARTUP_BUDGET_MS", DEFAULT_BUDGET_MS)),
        help="median budget in milliseconds (0 disables the check)",
    )
    args = parser.parse_args()

    if args.runs < 1:
        parser.error("--runs must be at least 1")
    if args.budget_ms < 0:
        parser.error("--budget-ms must not be negative")

    with tempfile.TemporaryDirectory(
        prefix="dotfiles-startup-", ignore_cleanup_errors=True
    ) as temporary:
        root = Path(temporary)
        environment = os.environ.copy()
        environment.pop("ZDOTDIR", None)
        environment.pop("LS_COLORS", None)
        environment["TERM"] = "xterm-256color"
        environment["XDG_STATE_HOME"] = str(root / "state")
        environment["XDG_CACHE_HOME"] = str(root / "cache")

        run_shell(environment)
        timings = []
        for _ in range(args.runs):
            elapsed, returncode = run_shell(environment)
            timings.append(elapsed)
            if returncode != 0:
                print("warning: zsh exited with status", returncode)

    median_ms = statistics.median(timings)
    print(f"zsh startup median: {median_ms:.1f} ms")
    print("runs: " + ", ".join(f"{value:.1f} ms" for value in timings))
    if args.budget_ms:
        print(f"budget: {args.budget_ms:.0f} ms")
        if median_ms > args.budget_ms:
            print(f"startup budget exceeded by {median_ms - args.budget_ms:.1f} ms")
            return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
