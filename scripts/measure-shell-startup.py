#!/usr/bin/env python3
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/measure-shell-startup.py
# @description Measure interactive shell startup time in an isolated XDG state
#              and cache, enforce per-shell median budgets and flag >20%
#              regressions against the tracked per-platform baseline.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         docs/SHELLS.md, justfile, docs/AUDIT.md
# ═══════════════════════════════════════════════════════════════════════════

"""Benchmark supported shells and enforce startup budgets and regressions."""

from __future__ import annotations

import argparse
import json
import math
import os
import platform
import shutil
import statistics
import subprocess
import tempfile
import time
from collections.abc import Sequence
from pathlib import Path

DEFAULT_RUNS = 5
DEFAULT_BASELINE = Path(__file__).with_name("shell-startup-baseline.json")
REGRESSION_PCT = 20.0
SHELLS: dict[str, tuple[Sequence[str], float]] = {
    "zsh": (("zsh", "-i", "-c", "exit"), 150.0),
    "bash": (("bash", "-i", "-c", "exit"), 600.0),
    "fish": (("fish", "-i", "-c", "exit"), 400.0),
    "nu": (("nu", "--login", "-c", "exit"), 250.0),
    "pwsh": (("pwsh", "-NoLogo", "-Command", "exit"), 1000.0),
}


def percentile(values: Sequence[float], percent: float) -> float:
    """Return the nearest-rank percentile (percent in 0..100)."""
    ordered = sorted(values)
    if not ordered:
        return 0.0
    rank = math.ceil(percent / 100.0 * len(ordered)) - 1
    return ordered[max(0, min(rank, len(ordered) - 1))]


def platform_key() -> str:
    """Return the baseline key for this host, e.g. darwin-arm64 or linux-x86_64-wsl."""
    system = platform.system().lower()
    machine = platform.machine().lower()
    if system == "linux":
        try:
            kernel = Path("/proc/version").read_text()
        except OSError:
            kernel = ""
        if os.environ.get("WSL_DISTRO_NAME") or "microsoft" in kernel.lower():
            return f"linux-{machine}-wsl"
    return f"{system}-{machine}"


def load_baseline(path: Path) -> dict:
    """Load a baseline JSON mapping platform keys to per-shell medians."""
    try:
        data = json.loads(path.read_text())
    except (OSError, ValueError):
        return {}
    return data if isinstance(data, dict) else {}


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


def run_shell(
    command: Sequence[str], environment: dict[str, str], cwd: str | None = None
) -> tuple[float, int]:
    started = time.perf_counter()
    result = subprocess.run(
        command,
        env=environment,
        cwd=cwd,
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
    parser.add_argument(
        "--baseline",
        default=str(DEFAULT_BASELINE),
        help=(
            "tracked per-platform baseline JSON; skipped when --budget-ms or "
            "STARTUP_BUDGET_MS is set"
        ),
    )
    parser.add_argument(
        "--no-baseline",
        action="store_true",
        help="disable the relative regression check",
    )
    parser.add_argument(
        "--regression-pct",
        type=float,
        default=REGRESSION_PCT,
        help=f"allowed regression over the baseline in percent (default: {REGRESSION_PCT:.0f})",
    )
    parser.add_argument(
        "--save-baseline",
        action="store_true",
        help="record the measured medians for this platform in the baseline file",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="enforce the checks even when the host load is high",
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
    if args.regression_pct < 0:
        parser.error("--regression-pct must not be negative")

    baseline_path = Path(args.baseline)
    baseline_entries = {} if args.no_baseline else load_baseline(baseline_path)
    platform = platform_key()
    baseline = baseline_entries.get(platform)
    baseline = baseline if isinstance(baseline, dict) else None
    env_budget = os.environ.get("STARTUP_BUDGET_MS")
    baseline_enabled = (
        not args.no_baseline
        and baseline is not None
        and args.budget_ms is None
        and not env_budget
    )
    if not args.no_baseline and baseline is None:
        print(
            f"baseline: no entry for {platform} in {baseline_path}; relative check skipped"
        )
    elif baseline_enabled and env_budget:
        print("baseline: skipped because STARTUP_BUDGET_MS scales the budgets")
    elif args.budget_ms is not None and not args.no_baseline:
        print("baseline: skipped because --budget-ms is an absolute override")

    try:
        load_average = os.getloadavg()[0]
    except OSError:
        load_average = 0.0
    cpu_count = os.cpu_count() or 1
    # Benchmarks are only meaningful on a reasonably quiet host. On a busy
    # machine report the numbers but do not fail: they are advisory only.
    timing_advisory = load_average > cpu_count * 0.5 and not args.strict
    print(
        f"system: load average {load_average:.2f} on {cpu_count} CPUs"
        + (" (timing checks are advisory: host is busy)" if timing_advisory else "")
    )

    failed = False
    measured: dict[str, float] = {}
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

            # Neutral cwd: a prompt rendered inside a Git repository would
            # include the repository's `git status` cost in the measurement.
            run_shell(shell_command, environment, cwd=temporary)
            timings: list[float] = []
            last_returncode = 0
            for _ in range(args.runs):
                elapsed, last_returncode = run_shell(
                    shell_command, environment, cwd=temporary
                )
                timings.append(elapsed)
                if last_returncode != 0:
                    print(
                        f"{name}: exited with status {last_returncode}",
                    )

        median_ms = statistics.median(timings)
        measured[name] = median_ms
        print(f"{name} startup median (p50): {median_ms:.1f} ms")
        print(f"  p95: {percentile(timings, 95):.1f} ms")
        print("  runs: " + ", ".join(f"{value:.1f} ms" for value in timings))
        print(f"  budget: {budget:.0f} ms")
        if last_returncode != 0:
            failed = True
        if median_ms > budget:
            print(f"  startup budget exceeded by {median_ms - budget:.1f} ms")
            if not timing_advisory:
                failed = True
        if baseline_enabled and name in baseline:
            base = float(baseline[name])
            limit = base * (1 + args.regression_pct / 100)
            delta_pct = (median_ms - base) / base * 100
            print(
                f"  baseline: {base:.1f} ms; {args.regression_pct:.0f}% limit "
                f"{limit:.1f} ms; now {delta_pct:+.1f}%"
            )
            if median_ms > limit:
                print(
                    f"  startup regression: {median_ms - limit:.1f} ms over the "
                    f"{args.regression_pct:.0f}% baseline limit"
                )
                if not timing_advisory:
                    failed = True
        elif baseline_enabled:
            print(f"  baseline: no {name} entry for {platform}; relative check skipped")

    if args.save_baseline and measured:
        baseline_entries[platform] = {**measured}
        baseline_path.write_text(
            json.dumps(baseline_entries, indent=2, sort_keys=True) + "\n"
        )
        print(f"baseline: recorded {platform} in {baseline_path}")

    if failed:
        print("startup budgets: FAILED")
        return 1
    print("startup budgets: OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
