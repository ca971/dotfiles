#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/sshd-hardening.sh
# @description Install the hardened sshd configuration on macOS, Linux and BSD:
#              a drop-in when sshd_config.d is included, otherwise a delimited
#              block appended to sshd_config. Validates with sshd -t, reloads
#              the service; --enable also enables it.
# @author      ca971
# @license     MIT
# @since       2026-12-25
# @see         docs/SSH.md, docs/sshd_config.d/99-dotfiles.conf
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source_file="$repo_dir/docs/sshd_config.d/99-dotfiles.conf"
etc_dir="${SSHD_ETC_DIR:-/etc/ssh}"
config="$etc_dir/sshd_config"
dropin_dir="$etc_dir/sshd_config.d"
dropin="$dropin_dir/99-dotfiles.conf"
begin_marker='# >>> dotfiles sshd hardening >>>'
end_marker='# <<< dotfiles sshd hardening <<<'

dry_run=0
enable=0
no_reload=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run) dry_run=1 ;;
    --enable) enable=1 ;;
    --no-reload) no_reload=1 ;;
    -h | --help)
      printf '%s\n' 'usage: sshd-hardening.sh [--dry-run] [--enable] [--no-reload]'
      exit 0
      ;;
    *)
      printf 'sshd-hardening: unknown argument: %s\n' "$1" >&2
      exit 2
      ;;
  esac
  shift
done

say() { printf 'sshd-hardening: %s\n' "$*"; }

[ -f "$source_file" ] || {
  printf 'sshd-hardening: missing %s\n' "$source_file" >&2
  exit 1
}

# Tests point SSHD_ETC_DIR at a scratch directory; otherwise we need root.
if [ "$(id -u)" -ne 0 ] && [ -z "${SSHD_ETC_DIR:-}" ]; then
  if command -v sudo >/dev/null 2>&1; then
    exec sudo -- bash "$0" "$@"
  fi
  printf 'sshd-hardening: root or sudo is required\n' >&2
  exit 1
fi

if [ ! -f "$config" ]; then
  say "no sshd_config at $config (sshd not installed); nothing to do"
  exit 0
fi

if [ "$dry_run" -eq 1 ]; then
  if [ -d "$dropin_dir" ] && grep -Eq '^[[:space:]]*Include[[:space:]]+.*sshd_config\.d' "$config"; then
    say "dry-run: would install drop-in $dropin"
  else
    say "dry-run: would append a hardening block to $config"
  fi
  exit 0
fi

# Drop-in when the main config includes sshd_config.d (macOS, Debian/Ubuntu,
# Fedora, Arch, WSL); a delimited block otherwise (OpenBSD, NetBSD, stock
# FreeBSD).
if [ -d "$dropin_dir" ] && grep -Eq '^[[:space:]]*Include[[:space:]]+.*sshd_config\.d' "$config"; then
  install -m 644 "$source_file" "$dropin"
  say "drop-in installed: $dropin"
else
  if grep -qF "$begin_marker" "$config"; then
    say "hardening block already present in $config"
  else
    block=$(mktemp)
    {
      printf '\n%s\n' "$begin_marker"
      cat "$source_file"
      printf '%s\n' "$end_marker"
    } >"$block"
    match_line=$(grep -nE '^[[:space:]]*Match[[:space:]]' "$config" | head -1 | cut -d: -f1 || true)
    if [ -n "$match_line" ]; then
      # Match blocks apply to everything below them: insert before the first.
      {
        head -n "$((match_line - 1))" "$config"
        cat "$block"
        tail -n "+$match_line" "$config"
      } >"$block.tmp"
      say "hardening block inserted before the first Match in $config"
    else
      {
        cat "$config"
        cat "$block"
      } >"$block.tmp"
      say "hardening block appended to $config"
    fi
    cat "$block.tmp" >"$config"
    rm -f "$block" "$block.tmp"
  fi
fi

sshd_bin=$(command -v sshd 2>/dev/null || true)
if [ -n "$sshd_bin" ] && [ "${SSHD_SKIP_VALIDATE:-0}" != "1" ]; then
  "$sshd_bin" -t -f "$config" && say 'sshd -t OK'
elif [ -z "$sshd_bin" ]; then
  say 'sshd binary not found; skipping validation'
fi

reload_sshd() {
  case "$(uname -s)" in
    Darwin) launchctl kickstart -k system/com.openssh.sshd ;;
    Linux)
      systemctl reload sshd 2>/dev/null ||
        systemctl reload ssh 2>/dev/null ||
        service ssh reload 2>/dev/null ||
        service sshd reload 2>/dev/null
      ;;
    FreeBSD | NetBSD) service sshd reload ;;
    OpenBSD) rcctl reload sshd ;;
    *) return 1 ;;
  esac
}

if [ "$no_reload" -eq 0 ]; then
  if reload_sshd 2>/dev/null; then
    say 'sshd reloaded'
  else
    say 'could not reload sshd (service not running, no init system, or sshd not enabled)'
  fi
fi

if [ "$enable" -eq 1 ]; then
  case "$(uname -s)" in
    Darwin)
      # systemsetup -setremotelogin on requires Full Disk Access; bootstrap
      # the launchd service directly.
      launchctl print system/com.openssh.sshd >/dev/null 2>&1 ||
        launchctl bootstrap system /System/Library/LaunchDaemons/ssh.plist
      ;;
    Linux)
      systemctl enable --now sshd 2>/dev/null ||
        systemctl enable --now ssh 2>/dev/null ||
        say 'could not enable sshd (no systemd?)'
      ;;
    FreeBSD)
      sysrc sshd_enable=YES >/dev/null 2>&1 || true
      service sshd start 2>/dev/null || true
      ;;
    OpenBSD)
      rcctl enable sshd >/dev/null 2>&1 || true
      rcctl start sshd >/dev/null 2>&1 || true
      ;;
    NetBSD)
      sysrc sshd=YES >/dev/null 2>&1 || true
      service sshd start 2>/dev/null || true
      ;;
  esac
  say 'sshd service enabled'
fi
