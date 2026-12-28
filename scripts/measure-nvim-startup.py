#!/usr/bin/env python3
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/measure-nvim-startup.py
# @description Measure headless Neovim startup time and enforce warm and cold
#              p50/p95 budgets from the tracked baseline.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         scripts/nvim-startup-baseline.json, home/dot_config/nvim/tests/integration.sh
# ═══════════════════════════════════════════════════════════════════════════

"""Measure headless Neovim startup and enforce warm/cold startup budgets.

The caller's XDG environment is used as-is: the configuration must already be
deployed at $XDG_CONFIG_HOME/nvim and its plugins installed under
$XDG_DATA_HOME. This script never creates or modifies a config.
"""

from __future__ import annotations

import argparse
import json
import math
import os
import platform
import re
import shutil
import subprocess
import sys
import tempfile
from collections.abc import Sequence
from pathlib import Path

DEFAULT_RUNS = 7
DEFAULT_BASELINE = Path(__file__).with_name("nvim-startup-baseline.json")
WARM_P50_MULTIPLIER = 3.0
WARM_P95_MULTIPLIER = 4.0
COLD_MULTIPLIER = 4.0
MEASUREMENT_TIMEOUT_SECONDS = 120


class MeasurementError(RuntimeError):
    """Raised when Neovim cannot be measured."""


def percentile(values: Sequence[float], percent: float) -> float:
    """Return the nearest-rank percentile (percent in 0..100)."""
    ordered = sorted(values)
    if not ordered:
        return 0.0
    rank = math.ceil(percent / 100.0 * len(ordered)) - 1
    return ordered[max(0, min(rank, len(ordered) - 1))]


def luac_cache_dir() -> Path:
    """Return the Lua bytecode cache directory used by the Neovim config."""
    data_home = os.environ.get("XDG_DATA_HOME")
    base = (
        Path(data_home).expanduser() if data_home else Path.home() / ".local" / "share"
    )
    return base / "nvim" / "luac"


def config_dir() -> Path:
    """Return the deployed Neovim config directory from the caller's XDG env."""
    config_home = os.environ.get("XDG_CONFIG_HOME")
    base = Path(config_home).expanduser() if config_home else Path.home() / ".config"
    return base / "nvim"


def measure_once(nvim: str, startuptime: Path) -> float:
    """Run one headless startup and return the last NVIM STARTED time in ms."""
    startuptime.unlink(missing_ok=True)
    try:
        result = subprocess.run(
            [nvim, "--headless", "--startuptime", str(startuptime), "+qa"],
            capture_output=True,
            text=True,
            timeout=MEASUREMENT_TIMEOUT_SECONDS,
            check=False,
        )
    except subprocess.TimeoutExpired as exc:
        raise MeasurementError(
            f"nvim did not finish within {MEASUREMENT_TIMEOUT_SECONDS}s"
        ) from exc
    except OSError as exc:
        raise MeasurementError(f"could not run {nvim!r}: {exc}") from exc

    if result.returncode != 0:
        output = (result.stderr or result.stdout or "").strip().splitlines()
        tail = "\n".join(output[-10:])
        raise MeasurementError(f"nvim exited with status {result.returncode}:\n{tail}")
    if not startuptime.exists():
        raise MeasurementError("nvim did not write the startuptime file")

    elapsed: float | None = None
    for line in startuptime.read_text(errors="replace").splitlines():
        if "NVIM STARTED" not in line:
            continue
        match = re.match(r"\s*([0-9]+(?:\.[0-9]+)?)", line)
        if match:
            elapsed = float(match.group(1))
    if elapsed is None:
        raise MeasurementError("startuptime file has no NVIM STARTED line")
    return elapsed


def remove_cache(path: Path) -> None:
    """Delete the Lua bytecode cache directory without touching anything else."""
    try:
        if path.is_symlink() or path.is_file():
            path.unlink()
        elif path.is_dir():
            shutil.rmtree(path)
    except OSError as exc:
        raise MeasurementError(
            f"could not delete bytecode cache {path}: {exc}"
        ) from exc


def measure(nvim: str, runs: int) -> tuple[list[float], list[float]]:
    """Measure warm startups, then one cold startup after deleting the cache."""
    with tempfile.TemporaryDirectory(prefix="nvim-startup-") as directory:
        startuptime = Path(directory) / "startuptime.log"
        warm = [measure_once(nvim, startuptime) for _ in range(runs)]
        remove_cache(luac_cache_dir())
        cold = [measure_once(nvim, startuptime)]
    return warm, cold


def summarize(samples: Sequence[float]) -> dict:
    """Return the summary fields used in reports and the baseline."""
    return {
        "runs": len(samples),
        "p50_ms": round(percentile(samples, 50), 2),
        "p95_ms": round(percentile(samples, 95), 2),
        "samples_ms": [round(value, 2) for value in samples],
    }


def budget_for(value: float, multiplier: float) -> int:
    """Return a generous budget rounded up to the next 10 ms."""
    return int(math.ceil(value * multiplier / 10.0) * 10)


def measurement_notes(runs: int) -> str:
    """Describe how the baseline was measured and how its budgets are derived."""
    host = f"{platform.system()} {platform.machine()}".strip()
    return (
        f"Local reference measured on {host} with Neovim 0.13.0 and the locked plugins "
        "installed under XDG_DATA_HOME, with the repo config symlinked into a temporary "
        "XDG_CONFIG_HOME and fresh temporary XDG_STATE_HOME/XDG_CACHE_HOME directories. "
        f"Warm: {runs} consecutive `nvim --headless --startuptime <tmp> +qa` runs with "
        "the existing Lua bytecode cache. Cold: one run after deleting "
        "$XDG_DATA_HOME/nvim/luac. The caller's XDG environment is used as-is; the config "
        "is expected at $XDG_CONFIG_HOME/nvim. "
        f"Budgets are {WARM_P50_MULTIPLIER:g}x the local warm p50, "
        f"{WARM_P95_MULTIPLIER:g}x the local warm p95 and {COLD_MULTIPLIER:g}x the local "
        "cold time, leaving headroom for slower CI runners."
    )


def build_baseline(warm: Sequence[float], cold: Sequence[float]) -> dict:
    """Build a baseline document from the measured warm and cold samples."""
    warm_p50 = percentile(warm, 50)
    warm_p95 = percentile(warm, 95)
    return {
        "notes": measurement_notes(len(warm)),
        "warm": {
            "runs": len(warm),
            "p50_ms": round(warm_p50, 2),
            "p95_ms": round(warm_p95, 2),
            "p50_budget_ms": budget_for(warm_p50, WARM_P50_MULTIPLIER),
            "p95_budget_ms": budget_for(warm_p95, WARM_P95_MULTIPLIER),
        },
        "cold": {
            "runs": len(cold),
            "ms": round(cold[0], 2),
            "budget_ms": budget_for(cold[0], COLD_MULTIPLIER),
        },
    }


def read_budgets(baseline: dict) -> dict[str, float]:
    """Extract the enforced budgets for this host.

    A `platforms.<platform.system()>` section may override the warm/cold
    budgets, so a slower CI runner family gets its own headroom.
    """
    try:
        warm = baseline["warm"]
        cold = baseline["cold"]
        override = (baseline.get("platforms") or {}).get(platform.system()) or {}
        warm_override = override.get("warm") or {}
        cold_override = override.get("cold") or {}
        return {
            "warm_p50_ms": float(
                warm_override.get("p50_budget_ms", warm["p50_budget_ms"])
            ),
            "warm_p95_ms": float(
                warm_override.get("p95_budget_ms", warm["p95_budget_ms"])
            ),
            "cold_ms": float(cold_override.get("budget_ms", cold["budget_ms"])),
        }
    except (KeyError, TypeError, ValueError) as exc:
        raise ValueError(f"invalid baseline budget fields: {exc}") from exc


def build_result(
    warm: Sequence[float], cold: Sequence[float], budgets: dict[str, float]
) -> dict:
    """Combine measurements, budgets and failures into a JSON-friendly result."""
    warm_summary = summarize(warm)
    cold_summary = {
        "runs": len(cold),
        "ms": round(cold[0], 2),
        "samples_ms": [round(value, 2) for value in cold],
    }
    failures = []
    if warm_summary["p50_ms"] > budgets["warm_p50_ms"]:
        failures.append(
            f"warm p50 {warm_summary['p50_ms']:.2f} ms exceeds budget {budgets['warm_p50_ms']:.2f} ms"
        )
    if warm_summary["p95_ms"] > budgets["warm_p95_ms"]:
        failures.append(
            f"warm p95 {warm_summary['p95_ms']:.2f} ms exceeds budget {budgets['warm_p95_ms']:.2f} ms"
        )
    if cold_summary["ms"] > budgets["cold_ms"]:
        failures.append(
            f"cold {cold_summary['ms']:.2f} ms exceeds budget {budgets['cold_ms']:.2f} ms"
        )
    return {
        "warm": {
            **warm_summary,
            "p50_budget_ms": budgets["warm_p50_ms"],
            "p95_budget_ms": budgets["warm_p95_ms"],
        },
        "cold": {**cold_summary, "budget_ms": budgets["cold_ms"]},
        "passed": not failures,
        "failures": failures,
    }


def print_report(result: dict) -> None:
    """Print a concise human-readable report."""
    warm = result["warm"]
    cold = result["cold"]
    print(
        f"warm startup: p50 {warm['p50_ms']:.2f} ms (budget {warm['p50_budget_ms']:.2f} ms), "
        f"p95 {warm['p95_ms']:.2f} ms (budget {warm['p95_budget_ms']:.2f} ms) "
        f"over {warm['runs']} runs"
    )
    print(f"cold startup: {cold['ms']:.2f} ms (budget {cold['budget_ms']:.2f} ms)")
    for failure in result["failures"]:
        print(f"FAIL: {failure}")
    if result["passed"]:
        print("OK: Neovim startup is within budget")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--runs",
        type=int,
        default=DEFAULT_RUNS,
        help=f"warm runs to measure (default: {DEFAULT_RUNS})",
    )
    parser.add_argument(
        "--baseline",
        type=Path,
        default=DEFAULT_BASELINE,
        help="baseline JSON to read (or rewrite with --update-baseline)",
    )
    parser.add_argument(
        "--update-baseline",
        action="store_true",
        help="rewrite the baseline JSON with the measurements and derived budgets",
    )
    parser.add_argument("--json", action="store_true", help="print the result as JSON")
    args = parser.parse_args()
    if args.runs < 1:
        parser.error("--runs must be at least 1")

    config = config_dir()
    if not (config / "init.lua").is_file():
        print(
            f"error: no Neovim config at {config}; deploy it at $XDG_CONFIG_HOME/nvim",
            file=sys.stderr,
        )
        return 1

    nvim = os.environ.get("NVIM_BIN") or "nvim"
    try:
        warm, cold = measure(nvim, args.runs)
    except MeasurementError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1

    if args.update_baseline:
        baseline = build_baseline(warm, cold)
        try:
            args.baseline.write_text(json.dumps(baseline, indent=2) + "\n")
        except OSError as exc:
            print(f"error: could not write {args.baseline}: {exc}", file=sys.stderr)
            return 1
        budgets = read_budgets(baseline)
        result = build_result(warm, cold, budgets)
        if args.json:
            print(json.dumps(result, indent=2))
        else:
            print(f"updated {args.baseline}")
            print_report(result)
        return 0

    try:
        baseline = json.loads(args.baseline.read_text())
        budgets = read_budgets(baseline)
    except FileNotFoundError:
        print(
            f"error: missing baseline {args.baseline}; run with --update-baseline",
            file=sys.stderr,
        )
        return 1
    except (OSError, ValueError) as exc:
        print(f"error: invalid baseline {args.baseline}: {exc}", file=sys.stderr)
        return 1

    result = build_result(warm, cold, budgets)
    if args.json:
        print(json.dumps(result, indent=2))
    else:
        print_report(result)
    return 0 if result["passed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
