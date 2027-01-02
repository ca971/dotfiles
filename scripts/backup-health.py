#!/usr/bin/env python3
"""Report freshness of the AI/local backups and of the last restore drill."""

from __future__ import annotations

import argparse
import json
import os
import platform
from datetime import UTC, datetime
from pathlib import Path

STAMP_FORMATS = ("%Y-%m-%dT%H-%M-%S%z", "%Y%m%dT%H%M%SZ")
DEFAULT_MAX_AGE_HOURS = 26.0
DEFAULT_DRILL_MAX_AGE_DAYS = 8.0


def now_utc() -> datetime:
    return datetime.now(UTC)


def parse_stamp(value: str) -> datetime:
    for fmt in STAMP_FORMATS:
        try:
            parsed = datetime.strptime(value, fmt)
        except ValueError:
            continue
        if parsed.tzinfo is None:
            parsed = parsed.replace(tzinfo=UTC)
        return parsed
    raise ValueError(f"invalid backup stamp: {value}")


def parse_iso(value: str) -> datetime:
    parsed = datetime.fromisoformat(value)
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=UTC)
    return parsed


def age_hours(moment: datetime, now: datetime) -> float:
    return max(0.0, (now - moment).total_seconds() / 3600.0)


def check_ai(home: Path, now: datetime, max_age_hours: float) -> dict:
    path = Path(
        os.environ.get(
            "BACKUP_STATUS_FILE",
            str(home / ".local/state/dotfiles/backup/status.json"),
        )
    ).expanduser()
    if not path.is_file():
        return {"ok": False, "path": str(path), "message": "no AI backup status"}
    try:
        status = json.loads(path.read_text(encoding="utf-8"))
        stamp = status["last_run"]
        parsed = parse_stamp(stamp)
        age = age_hours(parsed, now)
        ok = age <= max_age_hours
        return {
            "ok": ok,
            "path": str(path),
            "stamp": stamp,
            "age_hours": round(age, 2),
            "message": "fresh" if ok else f"older than {max_age_hours:g}h",
        }
    except Exception as exc:  # noqa: BLE001 - report malformed state
        return {"ok": False, "path": str(path), "message": f"invalid state: {exc}"}


def check_local(home: Path, now: datetime, max_age_hours: float) -> dict:
    path = Path(
        os.environ.get(
            "LOCAL_BACKUP_STATE_FILE",
            str(home / ".local/state/dotfiles/local-backup/last-success"),
        )
    ).expanduser()
    if not path.is_file():
        return {"ok": False, "path": str(path), "message": "no local backup status"}
    try:
        stamp = path.read_text(encoding="utf-8").strip()
        parsed = parse_stamp(stamp)
        age = age_hours(parsed, now)
        ok = age <= max_age_hours
        return {
            "ok": ok,
            "path": str(path),
            "stamp": stamp,
            "age_hours": round(age, 2),
            "message": "fresh" if ok else f"older than {max_age_hours:g}h",
        }
    except Exception as exc:  # noqa: BLE001 - report malformed state
        return {"ok": False, "path": str(path), "message": f"invalid state: {exc}"}


def check_drill(home: Path, now: datetime, max_age_days: float) -> dict:
    path = Path(
        os.environ.get(
            "BACKUP_DRILL_STATE_FILE",
            str(home / ".local/state/dotfiles/backup/last-drill.json"),
        )
    ).expanduser()
    if not path.is_file():
        return {"ok": False, "path": str(path), "message": "no restore drill yet"}
    try:
        state = json.loads(path.read_text(encoding="utf-8"))
        checked = parse_iso(state["checked_at"])
        age = (now - checked).total_seconds() / 86400.0
        ok = bool(state.get("ok")) and age <= max_age_days
        if not state.get("ok"):
            message = "last restore drill failed"
        elif age > max_age_days:
            message = f"older than {max_age_days:g}d"
        else:
            message = "fresh"
        return {
            "ok": ok,
            "path": str(path),
            "checked_at": state["checked_at"],
            "age_days": round(max(0.0, age), 2),
            "message": message,
        }
    except Exception as exc:  # noqa: BLE001 - report malformed state
        return {"ok": False, "path": str(path), "message": f"invalid state: {exc}"}


def check_timers(home: Path) -> dict:
    system = platform.system()
    if system == "Darwin":
        base = home / "Library/LaunchAgents"
        names = {
            "ai": "local.dotfiles.backup-ai.plist",
            "ai_prune": "local.dotfiles.backup-ai-prune.plist",
            "local": "local.dotfiles.backup-local.plist",
            "drill": "local.dotfiles.backup-drill.plist",
        }
    elif system == "Linux":
        base = home / ".config/systemd/user"
        names = {
            "ai": "dotfiles-backup-ai.timer",
            "ai_prune": "dotfiles-backup-ai-prune.timer",
            "local": "dotfiles-backup-local.timer",
            "drill": "dotfiles-backup-drill.timer",
        }
    else:
        return {"ok": True, "platform": system, "message": "timer check unsupported"}
    missing = [
        f"{key}:{name}" for key, name in names.items() if not (base / name).is_file()
    ]
    return {
        "ok": not missing,
        "platform": system,
        "base": str(base),
        "missing": missing,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--json", action="store_true", help="print machine-readable JSON"
    )
    parser.add_argument(
        "--warn-only",
        action="store_true",
        help="always exit 0 (useful from doctor)",
    )
    parser.add_argument(
        "--alert",
        action="store_true",
        help="send a backup-alert notification when unhealthy",
    )
    parser.add_argument(
        "--check-timers",
        action="store_true",
        help="also require the AI, prune, local and drill timers to be installed",
    )
    parser.add_argument(
        "--max-age-hours",
        type=float,
        default=float(os.environ.get("BACKUP_MAX_AGE_HOURS", DEFAULT_MAX_AGE_HOURS)),
    )
    parser.add_argument(
        "--drill-max-age-days",
        type=float,
        default=float(
            os.environ.get("BACKUP_DRILL_MAX_AGE_DAYS", DEFAULT_DRILL_MAX_AGE_DAYS)
        ),
    )
    args = parser.parse_args()

    home = Path(os.environ.get("HOME", str(Path.home())))
    now = now_utc()
    ai = check_ai(home, now, args.max_age_hours)
    local = check_local(home, now, args.max_age_hours)
    drill = check_drill(home, now, args.drill_max_age_days)
    timers = check_timers(home) if args.check_timers else None
    ok = bool(
        ai["ok"] and local["ok"] and drill["ok"] and (timers is None or timers["ok"])
    )
    report = {
        "ok": ok,
        "checked_at": now.isoformat().replace("+00:00", "Z"),
        "thresholds": {
            "backup_max_age_hours": args.max_age_hours,
            "drill_max_age_days": args.drill_max_age_days,
        },
        "ai": ai,
        "local": local,
        "drill": drill,
    }
    if timers is not None:
        report["timers"] = timers
    if args.json:
        print(json.dumps(report, indent=2, sort_keys=True))
    else:
        print(f"backup-health: {'OK' if ok else 'DEGRADED'}")
        for name in ("ai", "local", "drill"):
            item = report[name]
            detail = item.get("stamp") or item.get("checked_at") or ""
            age = item.get("age_hours")
            if age is None:
                age = item.get("age_days")
                unit = "d"
            else:
                unit = "h"
            suffix = f" last={detail} age={age}{unit}" if detail else ""
            print(
                f"  {name:<5} {'OK' if item['ok'] else 'FAIL':<4} "
                f"{item.get('message', '')}{suffix}"
            )
        if timers is not None:
            state = "OK" if timers["ok"] else "FAIL"
            detail = (
                f" missing={','.join(timers['missing'])}"
                if timers.get("missing")
                else f" base={timers.get('base', '')}"
            )
            print(f"  timers {state:<4}{detail}")
    if not ok:
        if args.alert:
            script = Path(__file__).resolve().parents[1] / "bin/backup-alert.sh"
            if script.is_file():
                import subprocess

                subprocess.run(
                    [
                        str(script),
                        "backup health is degraded (run: just backup-health)",
                    ],
                    check=False,
                )
        if args.warn_only:
            return 0
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
