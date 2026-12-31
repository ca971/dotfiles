#!/usr/bin/env python3
"""Generate or check the per-platform lockfile for platform-managed packages.

The lockfile records Homebrew formulae/casks, Mac App Store apps and VS Code
extensions per platform. It is derived from the same live snapshot used by
`just versions-snapshot` and reviewed weekly; it is not a substitute for
`mise.lock` or `uv.lock`, which pin tools with real lockfile semantics.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import platform
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SNAPSHOT = ROOT / "manifests" / "versions.snapshot.txt"
DEFAULT_LOCKFILE = ROOT / "manifests" / "platform-lock.json"
SNAPSHOT_SCRIPT = ROOT / "scripts" / "versions-snapshot.sh"


def platform_key() -> str:
    system = platform.system().lower()
    machine = platform.machine().lower()
    if system == "linux":
        try:
            version = Path("/proc/version").read_text()
        except OSError:
            version = ""
        if "microsoft" in version.lower() or "wsl" in version.lower():
            return f"linux-{machine}-wsl"
    return f"{system}-{machine}"


def parse_snapshot(text: str) -> dict[str, dict]:
    layers: dict[str, dict] = {
        "homebrew_formulae": {},
        "homebrew_casks": {},
        "mas_apps": {},
        "vscode_extensions": {},
    }
    for line in text.splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        parts = line.split("\t")
        kind = parts[0]
        if kind == "brew-formula" and len(parts) >= 3:
            layers["homebrew_formulae"][parts[1]] = parts[2]
        elif kind == "brew-cask" and len(parts) >= 3:
            layers["homebrew_casks"][parts[1]] = parts[2]
        elif kind == "vscode" and len(parts) >= 3:
            layers["vscode_extensions"][parts[1]] = parts[2]
        elif kind == "mas" and len(parts) >= 4:
            layers["mas_apps"][parts[1]] = {"version": parts[2], "id": parts[3]}
    return {name: dict(sorted(values.items())) for name, values in layers.items()}


def live_snapshot() -> str:
    result = subprocess.run(
        ["bash", str(SNAPSHOT_SCRIPT)],
        check=True,
        capture_output=True,
        text=True,
    )
    return result.stdout


def load_lockfile(path: Path) -> dict:
    if not path.is_file():
        return {"schema": 1, "platforms": {}}
    data = json.loads(path.read_text())
    if not isinstance(data, dict) or not isinstance(data.get("platforms"), dict):
        raise SystemExit(f"platform-lock: invalid lockfile: {path}")
    return data


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check", action="store_true", help="compare live packages to the lockfile"
    )
    parser.add_argument(
        "--live", action="store_true", help="read packages from the live system"
    )
    parser.add_argument("--snapshot", type=Path, default=DEFAULT_SNAPSHOT)
    parser.add_argument("--output", type=Path, default=DEFAULT_LOCKFILE)
    parser.add_argument(
        "--platform", default=None, help="override platform key (testing)"
    )
    args = parser.parse_args()

    key = args.platform or platform_key()
    raw = live_snapshot() if args.live else args.snapshot.read_text()
    layers = parse_snapshot(raw)
    if not any(layers.values()):
        print("platform-lock: no platform package data available; skipped")
        return 0

    lock = load_lockfile(args.output)
    if args.check:
        committed = lock["platforms"].get(key)
        if not isinstance(committed, dict):
            print(
                f"platform-lock: no entry for {key}; run just platform-lock",
                file=sys.stderr,
            )
            return 1
        # A layer is only comparable when its tool is available on this host.
        # This keeps the weekly macOS runner useful when mas/VS Code are absent.
        comparable = {name: values for name, values in layers.items() if values}
        skipped = sorted(name for name, values in layers.items() if not values)
        if not comparable:
            print(f"platform-lock: no package layers available for {key}; skipped")
            return 0
        committed_layers = {name: committed.get(name, {}) for name in comparable}
        if committed_layers == comparable:
            total = sum(len(values) for values in comparable.values())
            suffix = f"; skipped {', '.join(skipped)}" if skipped else ""
            print(f"platform-lock: OK ({key}, {total} packages{suffix})")
            return 0
        print(f"platform-lock: drift detected for {key}", file=sys.stderr)
        for name, new in comparable.items():
            old = committed_layers.get(name, {})
            for item in sorted(set(old) | set(new)):
                if old.get(item) != new.get(item):
                    print(
                        f"  {name}.{item}: {old.get(item)!r} -> {new.get(item)!r}",
                        file=sys.stderr,
                    )
        print("run: just platform-lock after reviewing the update", file=sys.stderr)
        return 1

    lock["platforms"][key] = {
        "generated": dt.date.today().isoformat(),
        **layers,
    }
    args.output.write_text(json.dumps(lock, indent=2, sort_keys=True) + "\n")
    total = sum(len(values) for values in layers.values())
    print(f"platform-lock: wrote {args.output} ({key}, {total} packages)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
