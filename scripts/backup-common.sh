#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/backup-common.sh
# @description Shared helpers for the pCloud-backed encrypted backups.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         scripts/backup.py, docs/BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

# shellcheck shell=bash

backup_remote_default() {
  printf '%s' "${LOCAL_BACKUP_REMOTE:-${BACKUP_REMOTE:-pcloud:dotfiles-backup}}"
}

backup_rclone_bin() {
  local candidate
  if [[ -n "${RCLONE_BIN:-}" ]]; then
    printf '%s' "$RCLONE_BIN"
    return 0
  fi
  if candidate="$(command -v rclone 2>/dev/null)" && [[ -n "$candidate" ]]; then
    printf '%s' "$candidate"
    return 0
  fi
  candidate="${HOME:?}/.local/share/mise/shims/rclone"
  if [[ -x "$candidate" ]]; then
    printf '%s' "$candidate"
    return 0
  fi
  printf 'backup: rclone is required for pCloud backups\n' >&2
  return 1
}

backup_machine_id() {
  local raw="" host hash file machine f
  if [[ -n "${BACKUP_MACHINE_ID:-}" ]]; then
    printf '%s' "$BACKUP_MACHINE_ID" | sed 's/[^A-Za-z0-9._-]/-/g; s/^-*//; s/-*$//'
    return 0
  fi
  file="${BACKUP_MACHINE_ID_FILE:-${HOME:?}/.local/state/dotfiles/machine-id}"
  if [[ -s "$file" ]]; then
    tr -d '[:space:]' <"$file"
    return 0
  fi
  for f in /etc/machine-id /var/lib/dbus/machine-id; do
    if [[ -s "$f" ]]; then
      raw="$(tr -d '[:space:]' <"$f")"
      break
    fi
  done
  if [[ -z "$raw" ]] && command -v ioreg >/dev/null 2>&1; then
    raw="$(ioreg -rd1 -c IOPlatformExpertDevice 2>/dev/null |
      sed -n 's/.*"IOPlatformUUID" = "\([^"]*\)".*/\1/p' | head -n 1)"
  fi
  [[ -n "$raw" ]] || raw="$(hostname)"
  host="$(hostname | sed 's/[^A-Za-z0-9._-]/-/g; s/^-*//; s/-*$//')"
  [[ -n "$host" ]] || host="machine"
  if command -v shasum >/dev/null 2>&1; then
    hash="$(printf '%s' "$raw" | shasum -a 256 | awk '{print substr($1, 1, 8)}')"
  else
    hash="$(printf '%s' "$raw" | sha256sum | awk '{print substr($1, 1, 8)}')"
  fi
  machine="$host-$hash"
  mkdir -p "$(dirname "$file")"
  printf '%s\n' "$machine" >"$file"
  chmod 600 "$file"
  printf '%s' "$machine"
}

backup_local_stamp() {
  date +%Y-%m-%dT%H-%M-%S%z
}
