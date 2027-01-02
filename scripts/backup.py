#!/usr/bin/env python3
"""Encrypted, portable AI backup engine for the dotfiles repository.

The engine is intentionally small and declarative: ``definitions/backup.toml``
lists the paths to archive for each AI harness, and this file owns the
transport (rclone or a local directory for tests), age encryption, manifests,
GFS retention and restore.
"""

from __future__ import annotations

import argparse
import fcntl
import glob
import hashlib
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import tarfile
import tempfile
import tomllib
from datetime import UTC, datetime
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_CONFIG = ROOT / "definitions/backup.toml"
DATASETS = (
    ("ai-config", "config", "config.tar.gz.age"),
    ("ai-state", "state", "state.tar.gz.age"),
    ("ai-secrets", "secrets", "secrets.tar.gz.age"),
)
STAMP_FORMAT = "%Y-%m-%dT%H-%M-%S%z"
LEGACY_STAMP_FORMAT = "%Y%m%dT%H%M%SZ"
STAMP_FORMATS = (STAMP_FORMAT, LEGACY_STAMP_FORMAT)


class BackupError(RuntimeError):
    """A user-facing backup error."""


def run(
    cmd: list[str],
    *,
    check: bool = True,
    capture: bool = True,
    env: dict[str, str] | None = None,
) -> subprocess.CompletedProcess[str]:
    proc = subprocess.run(cmd, check=False, text=True, capture_output=capture, env=env)
    if check and proc.returncode != 0:
        detail = (proc.stderr or proc.stdout or "").strip()
        raise BackupError(f"{cmd[0]} failed (exit {proc.returncode}): {detail}")
    return proc


def expand_home(value: str, home: Path) -> Path:
    if value == "~":
        return home
    if value.startswith("~/"):
        return home / value[2:]
    return Path(value)


def load_config(path: Path) -> dict[str, Any]:
    with path.open("rb") as handle:
        data = tomllib.load(handle)
    if data.get("meta", {}).get("schema") != 1:
        raise BackupError("definitions/backup.toml: unsupported schema")
    return data


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def sanitize(value: str) -> str:
    cleaned = re.sub(r"[^A-Za-z0-9._-]+", "-", value.strip())
    return cleaned.strip("-") or "machine"


def machine_id(cfg: dict[str, Any], home: Path) -> str:
    override = os.environ.get("BACKUP_MACHINE_ID")
    if override:
        return sanitize(override)
    path = expand_home(cfg["meta"]["machine_id_file"], home)
    if path.is_file():
        value = path.read_text(encoding="utf-8").strip()
        if value:
            return sanitize(value)
    raw = ""
    for candidate in ("/etc/machine-id", "/var/lib/dbus/machine-id"):
        if Path(candidate).is_file():
            raw = Path(candidate).read_text(encoding="utf-8").strip()
            if raw:
                break
    if not raw:
        try:
            out = subprocess.run(
                ["ioreg", "-rd1", "-c", "IOPlatformExpertDevice"],
                check=False,
                text=True,
                capture_output=True,
            )
            match = re.search(r'"IOPlatformUUID"\s*=\s*"([^"]+)"', out.stdout)
            raw = match.group(1) if match else socket.gethostname()
        except OSError:
            raw = socket.gethostname()
    value = f"{sanitize(socket.gethostname())}-{hashlib.sha256(raw.encode()).hexdigest()[:8]}"
    path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    path.write_text(value + "\n", encoding="utf-8")
    os.chmod(path, 0o600)
    return value


def read_recipients(cfg: dict[str, Any], home: Path) -> list[str]:
    values: list[str] = []
    override = os.environ.get("BACKUP_RECIPIENTS_FILE")
    paths: list[Path] = []
    if override:
        paths.append(expand_home(override, home))
    else:
        tracked = cfg["meta"].get("tracked_recipients_file")
        if tracked:
            tracked_path = Path(tracked)
            paths.append(
                tracked_path if tracked_path.is_absolute() else ROOT / tracked_path
            )
        local = cfg["meta"].get("recipients_file")
        if local:
            paths.append(expand_home(local, home))
        extra = os.environ.get("BACKUP_EXTRA_RECIPIENTS_FILE") or cfg["meta"].get(
            "extra_recipients_file"
        )
        if extra:
            paths.append(expand_home(extra, home))
    for path in paths:
        if path.is_file():
            values.extend(
                line.strip() for line in path.read_text(encoding="utf-8").splitlines()
            )
    if not values:
        identity = identity_path(home)
        if identity.is_file():
            out = run(["age-keygen", "-y", str(identity)]).stdout.strip()
            if out:
                values.append(out)
    recipients = list(dict.fromkeys(v for v in values if v and not v.startswith("#")))
    if not recipients:
        raise BackupError(
            "no age recipients found; provide definitions/backup-recipients.txt, "
            "~/.config/age/dotfiles-yubikey.txt.recipients or a recovery recipient"
        )
    return recipients


def identity_path(home: Path) -> Path:
    return expand_home(
        os.environ.get("AGE_IDENTITY", "~/.config/age/dotfiles-yubikey.txt"), home
    )


def encrypt_file(source: Path, output: Path, recipients: list[str]) -> None:
    cmd = ["age"]
    for recipient in recipients:
        cmd.extend(["-r", recipient])
    cmd.extend(["-o", str(output), str(source)])
    run(cmd)


def decrypt_file(source: Path, output: Path, identity: Path) -> None:
    run(["age", "-d", "-i", str(identity), "-o", str(output), str(source)])


def resolve_paths(home: Path, patterns: list[str]) -> list[str]:
    found: list[str] = []
    for pattern in patterns:
        if any(char in pattern for char in "*?["):
            matches = sorted(glob.glob(str(home / pattern)))
        else:
            candidate = home / pattern
            matches = (
                [str(candidate)] if candidate.exists() or candidate.is_symlink() else []
            )
        for match in matches:
            try:
                rel = Path(match).relative_to(home).as_posix()
            except ValueError:
                continue
            if rel not in found:
                found.append(rel)
    # Keep parent paths only once when a parent and child were both selected.
    result: list[str] = []
    for rel in sorted(found, key=lambda item: (item.count("/"), item)):
        if any(rel == parent or rel.startswith(parent + "/") for parent in result):
            continue
        result.append(rel)
    return sorted(result)


def dataset_sources(
    cfg: dict[str, Any], home: Path, kind: str
) -> tuple[list[str], set[str], list[str]]:
    paths: list[str] = []
    excludes: set[str] = set()
    harnesses: list[str] = []
    for name, adapter in cfg.get("harnesses", {}).items():
        excludes.update(adapter.get("exclude", []))
        selected = resolve_paths(home, adapter.get(kind, []))
        if selected:
            harnesses.append(name)
            for rel in selected:
                if rel not in paths:
                    paths.append(rel)
    return sorted(paths), excludes, harnesses


def create_archive(
    home: Path, paths: list[str], excludes: set[str], tar_path: Path
) -> None:
    if not paths:
        raise BackupError("nothing to archive")
    cmd = ["tar", "-C", str(home), "-czf", str(tar_path)]
    for pattern in sorted(excludes):
        cmd.append(f"--exclude={pattern}")
    cmd.extend(paths)
    env = os.environ.copy()
    env["COPYFILE_DISABLE"] = "1"
    run(cmd, env=env)


def remote_of(cfg: dict[str, Any]) -> str:
    return os.environ.get("BACKUP_REMOTE") or cfg["meta"]["remote"]


def secondary_remote_of(cfg: dict[str, Any]) -> str:
    return os.environ.get("BACKUP_SECONDARY_REMOTE") or cfg["meta"].get(
        "secondary_remote", ""
    )


def rclone_bin() -> str:
    override = os.environ.get("RCLONE_BIN")
    if override:
        return override
    found = shutil.which("rclone")
    if found:
        return found
    candidate = (
        Path(os.environ.get("HOME", str(Path.home())))
        / ".local/share/mise/shims/rclone"
    )
    if candidate.is_file():
        return str(candidate)
    return "rclone"


def is_remote(remote: str) -> bool:
    return ":" in remote and not remote.startswith(("/", "~", "."))


def remote_path(remote: str, *parts: str) -> str:
    if is_remote(remote):
        suffix = "/".join(part.strip("/") for part in parts if part)
        return remote.rstrip("/") + ("/" + suffix if suffix else "")
    return str(Path(remote).expanduser().joinpath(*[part for part in parts if part]))


def upload_file(local: Path, remote: str) -> None:
    if is_remote(remote):
        run(
            [
                rclone_bin(),
                "copyto",
                str(local),
                remote,
                "--retries",
                "3",
                "--low-level-retries",
                "10",
                "--timeout",
                "5m",
                "--contimeout",
                "30s",
            ]
        )
    else:
        target = Path(remote)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(local, target)


def upload_run(local_dir: Path, remote_dir: str) -> None:
    files = sorted(path for path in local_dir.iterdir() if path.name != "_SUCCESS")
    for path in files:
        upload_file(path, remote_path(remote_dir, path.name))
    upload_file(local_dir / "_SUCCESS", remote_path(remote_dir, "_SUCCESS"))
    if is_remote(remote_dir):
        run(
            [
                rclone_bin(),
                "check",
                str(local_dir),
                remote_dir,
                "--one-way",
                "--size-only",
            ]
        )
    else:
        target = Path(remote_dir)
        for path in sorted(local_dir.iterdir()):
            if not (target / path.name).is_file():
                raise BackupError(f"remote verification failed: missing {path.name}")


def list_run_dirs(remote_base: str) -> list[str]:
    if is_remote(remote_base):
        proc = run(
            [rclone_bin(), "lsf", "--dirs-only", remote_base.rstrip("/") + "/"],
            check=False,
        )
        if proc.returncode != 0:
            if proc.returncode == 3 or "not found" in (proc.stderr or "").lower():
                return []
            raise BackupError(f"rclone lsf failed: {proc.stderr.strip()}")
        return sorted(
            line.rstrip("/") for line in proc.stdout.splitlines() if line.strip()
        )
    base = Path(remote_base)
    if not base.is_dir():
        return []
    return sorted(path.name for path in base.iterdir() if path.is_dir())


def run_complete(remote_dir: str) -> bool:
    if is_remote(remote_dir):
        proc = run(
            [rclone_bin(), "lsf", "--files-only", remote_dir.rstrip("/") + "/"],
            check=False,
        )
        return proc.returncode == 0 and "_SUCCESS" in proc.stdout.splitlines()
    return (Path(remote_dir) / "_SUCCESS").is_file()


def download_run(remote_dir: str, local_dir: Path) -> None:
    local_dir.mkdir(parents=True, exist_ok=True)
    if is_remote(remote_dir):
        run(
            [
                rclone_bin(),
                "copy",
                remote_dir.rstrip("/") + "/",
                str(local_dir),
                "--retries",
                "3",
                "--low-level-retries",
                "10",
                "--timeout",
                "5m",
                "--contimeout",
                "30s",
            ]
        )
    else:
        source = Path(remote_dir)
        for item in source.iterdir():
            target = local_dir / item.name
            if item.is_dir():
                shutil.copytree(item, target, dirs_exist_ok=True)
            else:
                shutil.copy2(item, target)


def delete_run(remote_dir: str) -> None:
    if is_remote(remote_dir):
        run([rclone_bin(), "purge", remote_dir])
    else:
        shutil.rmtree(Path(remote_dir))


def parse_stamp(value: str) -> datetime:
    for fmt in STAMP_FORMATS:
        try:
            parsed = datetime.strptime(value, fmt)
        except ValueError:
            continue
        if parsed.tzinfo is None:
            parsed = parsed.replace(tzinfo=UTC)
        return parsed
    raise BackupError(f"invalid backup timestamp: {value}")


def format_stamp(moment: datetime) -> str:
    if moment.tzinfo is None:
        moment = moment.replace(tzinfo=UTC)
    return moment.astimezone().strftime(STAMP_FORMAT)


def sorted_stamp_names(names: list[str]) -> list[str]:
    parsed: list[tuple[datetime, str]] = []
    unparsed: list[str] = []
    for name in names:
        try:
            parsed.append((parse_stamp(name), name))
        except BackupError:
            unparsed.append(name)
    return [name for _, name in sorted(parsed, reverse=True)] + sorted(
        unparsed, reverse=True
    )


def current_time() -> datetime:
    override = os.environ.get("BACKUP_NOW")
    if override:
        return parse_stamp(override)
    return datetime.now(UTC)


def write_status(state_dir: Path, dataset: str, record: dict[str, Any]) -> None:
    state_dir.mkdir(parents=True, exist_ok=True, mode=0o700)
    path = state_dir / "status.json"
    try:
        status = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        status = {"datasets": {}}
    status.setdefault("datasets", {})[dataset] = record
    status["last_run"] = record.get("stamp")
    temp = path.with_suffix(".tmp")
    temp.write_text(
        json.dumps(status, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    os.chmod(temp, 0o600)
    temp.replace(path)


def lock_state(state_dir: Path) -> int:
    state_dir.mkdir(parents=True, exist_ok=True, mode=0o700)
    fd = os.open(state_dir / "backup.lock", os.O_CREAT | os.O_RDWR, 0o600)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError as exc:
        os.close(fd)
        raise BackupError("another backup is already running") from exc
    return fd


def git_commit() -> str:
    proc = run(["git", "-C", str(ROOT), "rev-parse", "--short", "HEAD"], check=False)
    return proc.stdout.strip() if proc.returncode == 0 else "unknown"


def backup_dataset(
    cfg: dict[str, Any],
    home: Path,
    machine: str,
    dataset: str,
    kind: str,
    archive_name: str,
    recipients: list[str],
    stamp: str,
    state_dir: Path,
) -> dict[str, Any] | None:
    paths, excludes, harnesses = dataset_sources(cfg, home, kind)
    if not paths:
        return None
    staging = state_dir / "staging" / f"{dataset}-{stamp}"
    if staging.exists():
        shutil.rmtree(staging)
    staging.mkdir(parents=True, mode=0o700)
    try:
        tar_path = staging / f"{kind}.tar.gz"
        create_archive(home, paths, excludes, tar_path)
        archive_path = staging / archive_name
        encrypt_file(tar_path, archive_path, recipients)
        tar_path.unlink()
        manifest = {
            "schema": 1,
            "dataset": dataset,
            "kind": kind,
            "archive": archive_name,
            "machine_id": machine,
            "hostname": socket.gethostname(),
            "created_at": stamp,
            "dotfiles_commit": git_commit(),
            "harnesses": harnesses,
            "source_paths": paths,
            "excludes": sorted(excludes),
            "sha256": sha256_file(archive_path),
            "size": archive_path.stat().st_size,
        }
        manifest_path = staging / "manifest.json"
        manifest_path.write_text(
            json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
        )
        encrypt_file(manifest_path, staging / "manifest.json.age", recipients)
        manifest_path.unlink()
        files = [archive_name, "manifest.json.age"]
        sums = "".join(f"{sha256_file(staging / name)}  {name}\n" for name in files)
        (staging / "SHA256SUMS").write_text(sums, encoding="utf-8")
        (staging / "_SUCCESS").write_text(f"{stamp}\n", encoding="utf-8")
        remote_dir = remote_path(remote_of(cfg), "machines", machine, dataset, stamp)
        upload_run(staging, remote_dir)
        secondary_remote = secondary_remote_of(cfg)
        secondary_dir = ""
        if secondary_remote:
            secondary_dir = remote_path(
                secondary_remote, "machines", machine, dataset, stamp
            )
            upload_run(staging, secondary_dir)
        record = {
            "stamp": stamp,
            "dataset": dataset,
            "remote": remote_dir,
            "secondary_remote": secondary_dir,
            "archive": archive_name,
            "size": archive_path.stat().st_size,
            "sha256": manifest["sha256"],
            "harnesses": harnesses,
            "sources": len(paths),
        }
        write_status(state_dir, dataset, record)
        return record
    finally:
        shutil.rmtree(staging, ignore_errors=True)


def already_backed_up_today(state_dir: Path, now: datetime) -> bool:
    try:
        status = json.loads((state_dir / "status.json").read_text(encoding="utf-8"))
        last = status.get("last_run")
        if not last:
            return False
        stamp = parse_stamp(last)
        return stamp.astimezone().date() == now.astimezone().date()
    except (OSError, json.JSONDecodeError, BackupError):
        return False


def prune_due(state_dir: Path, days: int, now: datetime) -> bool:
    if days <= 0:
        return True
    try:
        data = json.loads((state_dir / "last_prune.json").read_text(encoding="utf-8"))
        last = datetime.fromisoformat(data["last_prune"])
        return (now - last).total_seconds() >= days * 86400
    except (OSError, json.JSONDecodeError, KeyError, ValueError):
        return True


def cmd_backup(args: argparse.Namespace, cfg: dict[str, Any], home: Path) -> int:
    state_dir = expand_home(cfg["meta"]["state_dir"], home)
    fd = lock_state(state_dir)
    try:
        recipients = read_recipients(cfg, home)
        machine = machine_id(cfg, home)
        now = current_time()
        if args.once_per_day and already_backed_up_today(state_dir, now):
            print("backup: skipped (already backed up today)")
            return 0
        stamp = format_stamp(now)
        records = []
        for dataset, kind, archive_name in DATASETS:
            if args.dataset and dataset not in args.dataset:
                continue
            record = backup_dataset(
                cfg,
                home,
                machine,
                dataset,
                kind,
                archive_name,
                recipients,
                stamp,
                state_dir,
            )
            if record:
                records.append(record)
                print(f"backup: {dataset} {record['size']} bytes -> {record['remote']}")
        if not records:
            raise BackupError("no AI harness data found under $HOME")
        print(
            f"backup: OK ({len(records)} dataset(s), machine {machine}, stamp {stamp})"
        )
        return 0
    finally:
        fcntl.flock(fd, fcntl.LOCK_UN)
        os.close(fd)


def verify_sha256sums(run_dir: Path) -> None:
    sums = run_dir / "SHA256SUMS"
    if not sums.is_file():
        raise BackupError(f"missing {sums}")
    for line in sums.read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        expected, name = line.split(None, 1)
        name = name.strip()
        if name.startswith("/") or ".." in Path(name).parts:
            raise BackupError(f"unsafe checksum entry: {name}")
        target = run_dir / name
        if not target.is_file():
            raise BackupError(f"checksum target missing: {name}")
        if sha256_file(target) != expected:
            raise BackupError(f"checksum mismatch: {name}")


def latest_run(remote_base: str, stamp: str | None = None) -> tuple[str, str]:
    names = [stamp] if stamp else sorted_stamp_names(list_run_dirs(remote_base))
    for name in names:
        candidate = remote_base.rstrip("/") + "/" + name
        if run_complete(candidate):
            return name, candidate
    raise BackupError(f"no complete backup found under {remote_base}")


def cmd_prune(args: argparse.Namespace, cfg: dict[str, Any], home: Path) -> int:
    retention = cfg.get("retention", {})
    min_age = (
        args.min_age_days
        if args.min_age_days is not None
        else int(retention.get("min_age_days", 7))
    )
    now = current_time()
    state_dir = expand_home(cfg["meta"]["state_dir"], home)
    if args.if_due_days and not prune_due(state_dir, args.if_due_days, now):
        print("prune: skipped (not due yet)")
        return 0
    machine = machine_id(cfg, home)
    remote = remote_of(cfg)
    dataset_names = args.dataset or [key for key in retention if key != "min_age_days"]
    removed = kept = 0
    for dataset in dataset_names:
        policy = retention.get(dataset, {})
        daily = args.daily if args.daily is not None else int(policy.get("daily", 0))
        weekly = (
            args.weekly if args.weekly is not None else int(policy.get("weekly", 0))
        )
        monthly = (
            args.monthly if args.monthly is not None else int(policy.get("monthly", 0))
        )
        remote_base = remote_path(remote, "machines", machine, dataset)
        items = []
        for name in list_run_dirs(remote_base):
            try:
                dt = parse_stamp(name)
            except BackupError:
                continue
            if run_complete(remote_path(remote_base, name)):
                items.append((dt, name))
        items.sort(reverse=True)
        keep: set[str] = {name for _, name in items[:2]}
        keep.update(name for _, name in items[:daily])
        seen_weeks: set[tuple[int, int]] = set()
        for dt, name in items:
            iso = dt.isocalendar()
            week = (iso.year, iso.week)
            if week in seen_weeks:
                continue
            if len(seen_weeks) >= weekly:
                break
            seen_weeks.add(week)
            keep.add(name)
        seen_months: set[tuple[int, int]] = set()
        for dt, name in items:
            month = (dt.year, dt.month)
            if month in seen_months:
                continue
            if len(seen_months) >= monthly:
                break
            seen_months.add(month)
            keep.add(name)
        for dt, name in items:
            if (now - dt).total_seconds() < min_age * 86400:
                keep.add(name)
        for _, name in items:
            target = remote_path(remote_base, name)
            if name in keep:
                kept += 1
                continue
            if args.yes and not args.dry_run:
                delete_run(target)
                removed += 1
                print(f"prune: removed {dataset}/{name}")
            else:
                print(f"prune: would remove {dataset}/{name}")
    mode = "dry-run" if args.dry_run or not args.yes else "applied"
    if args.yes and not args.dry_run:
        state_dir.mkdir(parents=True, exist_ok=True, mode=0o700)
        marker = state_dir / "last_prune.json"
        marker.write_text(
            json.dumps({"last_prune": now.isoformat()}) + "\n", encoding="utf-8"
        )
        os.chmod(marker, 0o600)
    print(f"prune: {mode}; kept {kept}, removed {removed}")
    return 0


def cmd_status(args: argparse.Namespace, cfg: dict[str, Any], home: Path) -> int:
    state_dir = expand_home(cfg["meta"]["state_dir"], home)
    path = state_dir / "status.json"
    if not path.is_file():
        print("backup: no local status yet")
        return 0
    status = json.loads(path.read_text(encoding="utf-8"))
    for dataset, record in sorted(status.get("datasets", {}).items()):
        print(
            f"{dataset}: last={record.get('stamp', '?')} size={record.get('size', '?')} "
            f"remote={record.get('remote', '?')}"
        )
    return 0


def cmd_list(args: argparse.Namespace, cfg: dict[str, Any], home: Path) -> int:
    machine = machine_id(cfg, home)
    remote = remote_of(cfg)
    for dataset, _, _ in DATASETS:
        base = remote_path(remote, "machines", machine, dataset)
        for name in sorted_stamp_names(list_run_dirs(base)):
            mark = "complete" if run_complete(remote_path(base, name)) else "incomplete"
            print(f"{dataset}/{name} {mark}")
    return 0


def extract_archive(archive: Path, target: Path) -> None:
    target.mkdir(parents=True, exist_ok=True)
    with tarfile.open(archive, "r:gz") as tar:
        members = tar.getmembers()
        for member in members:
            name = Path(member.name)
            if name.is_absolute() or ".." in name.parts:
                raise BackupError(f"unsafe archive member: {member.name}")
        # Python 3.15's default extraction filter rejects absolute symlinks.
        # Extract regular entries first, then recreate only links that stay
        # inside the target. Absolute links are rewritten to a relative path
        # when their target is present in the restored tree; otherwise they
        # are skipped with a warning.
        links: list[tarfile.TarInfo] = []
        for member in members:
            if member.issym() or member.islnk():
                links.append(member)
                continue
            try:
                tar.extract(member, target, filter="data")
            except TypeError:
                tar.extract(member, target)
        target_resolved = target.resolve()
        for member in links:
            dest = target / member.name
            dest.parent.mkdir(parents=True, exist_ok=True)
            if member.islnk():
                link_target = (target / member.linkname).resolve()
                if (
                    link_target != target_resolved
                    and target_resolved not in link_target.parents
                ) or not link_target.exists():
                    print(
                        f"restore: skipped unsafe hardlink {member.name} -> "
                        f"{member.linkname}",
                        file=sys.stderr,
                    )
                    continue
                if dest.exists() or dest.is_symlink():
                    dest.unlink()
                os.link(link_target, dest)
                continue
            link = member.linkname
            if os.path.isabs(link):
                parts = Path(link).parts
                resolved: Path | None = None
                for index in range(1, len(parts)):
                    candidate = target / Path(*parts[index:])
                    if candidate.exists():
                        resolved = candidate
                        break
                if resolved is None:
                    print(
                        f"restore: skipped unsafe symlink {member.name} -> {link}",
                        file=sys.stderr,
                    )
                    continue
                link = os.path.relpath(resolved, dest.parent)
            else:
                candidate = (dest.parent / link).resolve()
                if (
                    candidate != target_resolved
                    and target_resolved not in candidate.parents
                ):
                    print(
                        f"restore: skipped unsafe symlink {member.name} -> {link}",
                        file=sys.stderr,
                    )
                    continue
            if dest.exists() or dest.is_symlink():
                dest.unlink()
            os.symlink(link, dest)


def copy_harness_paths(
    cfg: dict[str, Any],
    home: Path,
    extracted: Path,
    target: Path,
    harnesses: list[str],
    kind: str,
) -> int:
    copied = 0
    for harness in harnesses:
        adapter = cfg.get("harnesses", {}).get(harness)
        if not adapter:
            continue
        for pattern in adapter.get(kind, []):
            for source in sorted(extracted.glob(pattern)):
                rel = source.relative_to(extracted)
                dest = target / rel
                if source.is_dir():
                    shutil.copytree(source, dest, dirs_exist_ok=True)
                else:
                    dest.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(source, dest)
                copied += 1
    return copied


def cmd_restore(args: argparse.Namespace, cfg: dict[str, Any], home: Path) -> int:
    machine = args.machine or machine_id(cfg, home)
    remote = remote_of(cfg)
    datasets = args.dataset or ["ai-config", "ai-state"]
    if args.with_secrets and "ai-secrets" not in datasets:
        datasets.append("ai-secrets")
    identity = identity_path(home)
    if not identity.is_file():
        raise BackupError(f"missing age identity: {identity}")
    target = Path(args.target).expanduser() if args.target else home
    created_top: set[str] = set()
    with tempfile.TemporaryDirectory(prefix="dotfiles-restore-") as tmp:
        temp = Path(tmp)
        for dataset in datasets:
            base = remote_path(remote, "machines", machine, dataset)
            stamp, remote_dir = latest_run(base, args.stamp)
            local_run = temp / dataset
            download_run(remote_dir, local_run)
            verify_sha256sums(local_run)
            manifest_path = local_run / "manifest.json.age"
            manifest_file = temp / f"{dataset}-manifest.json"
            decrypt_file(manifest_path, manifest_file, identity)
            manifest = json.loads(manifest_file.read_text(encoding="utf-8"))
            archive = local_run / manifest["archive"]
            if sha256_file(archive) != manifest["sha256"]:
                raise BackupError(f"manifest checksum mismatch for {dataset}")
            decrypted = temp / f"{dataset}.tar.gz"
            decrypt_file(archive, decrypted, identity)
            if args.dry_run or args.drill:
                with tarfile.open(decrypted, "r:gz") as tar:
                    names = [member.name for member in tar.getmembers()]
                print(f"restore: {dataset}/{stamp}: {len(names)} entries (verified)")
                continue
            extract_dir = temp / f"{dataset}-extract"
            extract_archive(decrypted, extract_dir)
            if args.harness:
                conflicts = []
                for harness in args.harness:
                    adapter = cfg.get("harnesses", {}).get(harness, {})
                    for kind in ("config", "state", "secrets"):
                        for pattern in adapter.get(kind, []):
                            for source in extracted_glob(extract_dir, pattern):
                                if (target / source.relative_to(extract_dir)).exists():
                                    conflicts.append(
                                        str(source.relative_to(extract_dir))
                                    )
                if conflicts and not args.force:
                    raise BackupError(
                        f"target has existing paths; use --force: {conflicts[:3]}"
                    )
                copied = copy_harness_paths(
                    cfg, home, extract_dir, target, args.harness, "config"
                )
                copied += copy_harness_paths(
                    cfg, home, extract_dir, target, args.harness, "state"
                )
                copied += copy_harness_paths(
                    cfg, home, extract_dir, target, args.harness, "secrets"
                )
                print(
                    f"restore: {dataset}/{stamp}: copied {copied} harness path(s) into {target}"
                )
            else:
                conflicts = [
                    item.name
                    for item in extract_dir.iterdir()
                    if (target / item.name).exists() and item.name not in created_top
                ]
                if conflicts and not args.force:
                    raise BackupError(
                        f"target {target} has existing paths; use --force: "
                        f"{conflicts[:3]}"
                    )
                for item in extract_dir.iterdir():
                    dest = target / item.name
                    if item.is_dir():
                        shutil.copytree(item, dest, dirs_exist_ok=True)
                    else:
                        dest.parent.mkdir(parents=True, exist_ok=True)
                        shutil.copy2(item, dest)
                    created_top |= {item.name}
                print(f"restore: {dataset}/{stamp}: restored into {target}")
    return 0


def extracted_glob(base: Path, pattern: str) -> list[Path]:
    return sorted(base.glob(pattern))


def main() -> int:
    parser = argparse.ArgumentParser(prog="backup")
    parser.add_argument("--config", default=str(DEFAULT_CONFIG))
    sub = parser.add_subparsers(dest="command", required=True)
    backup = sub.add_parser("backup")
    backup.add_argument(
        "--dataset", action="append", choices=["ai-config", "ai-state", "ai-secrets"]
    )
    backup.add_argument("--once-per-day", action="store_true")
    backup.set_defaults(func=cmd_backup)
    prune = sub.add_parser("prune")
    prune.add_argument(
        "--dataset",
        action="append",
        choices=["ai-config", "ai-state", "ai-secrets", "local"],
    )
    prune.add_argument("--daily", type=int)
    prune.add_argument("--weekly", type=int)
    prune.add_argument("--monthly", type=int)
    prune.add_argument("--min-age-days", type=int)
    prune.add_argument("--if-due-days", type=int)
    prune.add_argument("--dry-run", action="store_true")
    prune.add_argument("--yes", action="store_true")
    prune.set_defaults(func=cmd_prune)
    status = sub.add_parser("status")
    status.set_defaults(func=cmd_status)
    listing = sub.add_parser("list")
    listing.set_defaults(func=cmd_list)
    restore = sub.add_parser("restore")
    restore.add_argument("--machine")
    restore.add_argument("--stamp")
    restore.add_argument(
        "--dataset", action="append", choices=["ai-config", "ai-state", "ai-secrets"]
    )
    restore.add_argument("--with-secrets", action="store_true")
    restore.add_argument("--target")
    restore.add_argument("--harness", action="append")
    restore.add_argument("--force", action="store_true")
    restore.add_argument("--dry-run", action="store_true")
    restore.add_argument("--drill", action="store_true")
    restore.set_defaults(func=cmd_restore)
    args = parser.parse_args()
    home = Path(os.environ.get("HOME", str(Path.home())))
    cfg = load_config(Path(args.config))
    try:
        return args.func(args, cfg, home)
    except BackupError as exc:
        print(f"backup: error: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
