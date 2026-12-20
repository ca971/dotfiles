#!/usr/bin/env python3
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/measure-shell-startup.py
# @description Measure interactive shell startup time in an isolated XDG state
#              and cache, and enforce per-shell median budgets.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         docs/SHELLS.md, justfile, docs/AUDIT.md
# ═══════════════════════════════════════════════════════════════════════════

"""Benchmark supported shells and enforce their startup budgets."""

from __future__ import annotations

import argparse
import os
import shutil
import statistics
import subprocess
import tempfile
import time
from collections.abc import Sequence

DEFAULT_RUNS = 5
SHELLS: dict[str, tuple[Sequence[str], float]] = {
    "zsh": (("zsh", "-i", "-c", "exit"), 300.0),
    "bash": (("bash", "-i", "-c", "exit"), 600.0),
    "fish": (("fish", "-i", "-c", "exit"), 400.0),
    "nu": (("nu", "--login", "-c", "exit"), 250.0),
    "pwsh": (("pwsh", "-NoLogo", "-Command", "exit"), 1000.0),
}


def measurement_path() -> str:
    """Return a small base PATH; the shell itself applies the dotfiles PATH."""
    entries = [
        "/usr/local/sbin",
        "/usr/local/bin",
        "/usr/sbin",
        "/usr/bin",
        "/sbin",
        "/bin",
        "/opt/homebrew/bin",
        "/opt/homebrew/sbin",
        "/home/linuxbrew/.linuxbrew/bin",
        "/home/linuxbrew/.linuxbrew/sbin",
    ]
    return os.pathsep.join(dict.fromkeys(entries))


def run_shell(command: Sequence[str], environment: dict[str, str]) -> tuple[float, int]:
    started = time.perf_counter()
    result = subprocess.run(
        command,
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
        default=None,
        help=(
            "override every shell's median budget; defaults to per-shell values. "
            "STARTUP_BUDGET_MS keeps its historical zsh meaning and scales the "
            "other budgets proportionally"
        ),
    )
    parser.add_argument(
        "--shells",
        default=",".join(SHELLS),
        help="comma-separated shells to measure (default: all)",
    )
    args = parser.parse_args()

    if args.runs < 1:
        parser.error("--runs must be at least 1")
    names = [name.strip() for name in args.shells.split(",") if name.strip()]
    unknown = sorted(set(names) - set(SHELLS))
    if not names or unknown:
        parser.error(f"unknown shell(s): {', '.join(unknown) or '<empty>'}")

    budget_scale = 1.0
    if args.budget_ms is None:
        raw_budget = os.environ.get("STARTUP_BUDGET_MS")
        if raw_budget:
            env_budget = float(raw_budget)
            if env_budget < 0:
                parser.error("STARTUP_BUDGET_MS must not be negative")
            budget_scale = env_budget / SHELLS["zsh"][1]
    if args.budget_ms is not None and args.budget_ms < 0:
        parser.error("--budget-ms must not be negative")

    failed = False
    for name in names:
        command, default_budget = SHELLS[name]
        budget = (
            default_budget * budget_scale if args.budget_ms is None else args.budget_ms
        )
        executable = shutil.which(command[0])
        if executable is None:
            print(f"{name}: skipped: {command[0]} is not installed")
            failed = True
            continue
        shell_command = (executable, *command[1:])
        with tempfile.TemporaryDirectory(
            prefix=f"dotfiles-{name}-startup-", ignore_cleanup_errors=True
        ) as temporary:
            environment = os.environ.copy()
            environment.pop("ZDOTDIR", None)
            environment.pop("LS_COLORS", None)
            environment["TERM"] = "xterm-256color"
            if name != "zsh":
                environment["PATH"] = measurement_path()
            environment["XDG_STATE_HOME"] = os.path.join(temporary, "state")
            environment["XDG_CACHE_HOME"] = os.path.join(temporary, "cache")

            run_shell(shell_command, environment)
            timings: list[float] = []
            last_returncode = 0
            for _ in range(args.runs):
                elapsed, last_returncode = run_shell(shell_command, environment)
                timings.append(elapsed)
                if last_returncode != 0:
                    print(
                        f"{name}: exited with status {last_returncode}",
                    )

        median_ms = statistics.median(timings)
        print(f"{name} startup median: {median_ms:.1f} ms")
        print("  runs: " + ", ".join(f"{value:.1f} ms" for value in timings))
        print(f"  budget: {budget:.0f} ms")
        if last_returncode != 0:
            failed = True
        if median_ms > budget:
            print(f"  startup budget exceeded by {median_ms - budget:.1f} ms")
            failed = True

    if failed:
        print("startup budgets: FAILED")
        return 1
    print("startup budgets: OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
