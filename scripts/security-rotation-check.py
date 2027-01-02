#!/usr/bin/env python3
"""Check age identity, recovery key, permissions and backup recipients."""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import time
from pathlib import Path


def mode_ok(path: Path) -> bool:
    return (path.stat().st_mode & 0o077) == 0


def public_key(path: Path) -> str:
    text = path.read_text(encoding="utf-8")
    match = re.search(r"^# public key:\s*(\S+)", text, re.MULTILINE)
    if match:
        return match.group(1)
    result = subprocess.run(
        ["age-keygen", "-y", str(path)],
        capture_output=True,
        text=True,
        check=False,
    )
    return result.stdout.strip() if result.returncode == 0 else ""


def recipients(path: Path) -> set[str]:
    if not path.is_file():
        return set()
    return {
        line.strip()
        for line in path.read_text(encoding="utf-8").splitlines()
        if line.strip() and not line.lstrip().startswith("#")
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--json", action="store_true", help="print JSON")
    parser.add_argument(
        "--warn-only",
        action="store_true",
        help="always exit 0 (useful from doctor)",
    )
    parser.add_argument(
        "--max-age-days",
        type=int,
        default=None,
        help="fail when a private age identity is older than this many days",
    )
    args = parser.parse_args()
    if args.max_age_days is not None and args.max_age_days < 0:
        parser.error("--max-age-days must be a non-negative integer")

    home = Path(os.environ.get("HOME", str(Path.home())))
    repo = Path(
        os.environ.get("DOTFILES_DIR", str(home / "dev/src/github.com/ca971/dotfiles"))
    )
    age_dir = home / ".config/age"
    yubikey = age_dir / "dotfiles-yubikey.txt"
    recovery = age_dir / "dotfiles-recovery.txt"
    yubikey_recipients = age_dir / "dotfiles-yubikey.txt.recipients"
    tracked = repo / "definitions/backup-recipients.txt"

    checks: dict[str, dict] = {}
    ok = True
    for name, path in (
        ("yubikey_identity", yubikey),
        ("recovery_identity", recovery),
        ("yubikey_recipients", yubikey_recipients),
        ("tracked_recipients", tracked),
    ):
        exists = path.is_file()
        # The tracked recipient list is public; private identities and local
        # recipient files must not be group/world readable.
        secure = (
            exists
            if name == "tracked_recipients"
            else (mode_ok(path) if exists else False)
        )
        checks[name] = {
            "ok": exists and secure,
            "path": str(path),
            "exists": exists,
            "mode_ok": secure,
        }
        if not (exists and secure):
            ok = False

    recovery_key = public_key(recovery) if recovery.is_file() else ""
    tracked_set = recipients(tracked)
    yubikey_set = recipients(yubikey_recipients)
    recovery_tracked = bool(recovery_key and recovery_key in tracked_set)
    checks["recovery_recipient"] = {
        "ok": recovery_tracked,
        "tracked": recovery_tracked,
        "recipient": recovery_key[:18] + "..." if recovery_key else "",
    }
    checks["yubikey_recipient_count"] = {
        "ok": len(yubikey_set) > 0,
        "count": len(yubikey_set),
    }
    if not recovery_tracked or not yubikey_set:
        ok = False

    if args.max_age_days is not None:
        now = time.time()
        for name, path in (
            ("yubikey_identity", yubikey),
            ("recovery_identity", recovery),
        ):
            if not path.is_file():
                continue
            age_days = max(0.0, (now - path.stat().st_mtime) / 86400.0)
            fresh = age_days <= args.max_age_days
            checks[f"{name}_age"] = {
                "ok": fresh,
                "age_days": round(age_days, 1),
                "max_age_days": args.max_age_days,
            }
            if not fresh:
                ok = False

    report = {"ok": ok, "checks": checks}
    if args.json:
        print(json.dumps(report, indent=2, sort_keys=True))
    else:
        print(f"security-rotation-check: {'OK' if ok else 'FAILED'}")
        for name, item in checks.items():
            state = "OK" if item["ok"] else "FAIL"
            detail = ""
            if "mode_ok" in item:
                detail = f" exists={item['exists']} mode_ok={item['mode_ok']}"
            elif name == "yubikey_recipient_count":
                detail = f" count={item['count']}"
            elif name == "recovery_recipient":
                detail = f" tracked={item['tracked']}"
            elif name.endswith("_age"):
                detail = (
                    f" age_days={item['age_days']} max_age_days={item['max_age_days']}"
                )
            print(f"  {name:<24} {state}{detail}")
    if not ok and args.warn_only:
        return 0
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
