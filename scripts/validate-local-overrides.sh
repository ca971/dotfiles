#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/validate-local-overrides.sh
# @description Validate the machine-local override SSOT in local/: recursive
#              permissions, structure and syntax of shell/Ghostty/WezTerm files.
# @author      ca971
# @license     MIT
# @since       2026-12-30
# @see         docs/LOCAL-OVERRIDES.md, scripts/audit-local-permissions.sh
# ═══════════════════════════════════════════════════════════════════════════

set -eu

repo_dir=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
local_dir="${LOCAL_OVERRIDES_DIR:-${DOTFILES_DIR:-$repo_dir}/local}"
problems=0
checks=0

fail() {
  printf 'local overrides: %s\n' "$*" >&2
  problems=1
}

if [ ! -d "$local_dir" ]; then
  printf 'local overrides: not initialised (%s); run: dot local init\n' "$local_dir"
  exit 0
fi

# Permissions are owned by the recursive audit script.
if ! DOTFILES_LOCAL_DIR="$local_dir" sh "$repo_dir/scripts/audit-local-permissions.sh" >/dev/null 2>&1; then
  printf 'local overrides: insecure permissions detected:\n' >&2
  DOTFILES_LOCAL_DIR="$local_dir" sh "$repo_dir/scripts/audit-local-permissions.sh" >&2 || true
  problems=1
fi

check_shell() {
  file=$1
  shell=$2
  [ -f "$file" ] || return 0
  command -v "$shell" >/dev/null 2>&1 || return 0
  if ! "$shell" -n "$file" >/dev/null 2>&1; then
    fail "syntax error in $file"
  fi
  checks=$((checks + 1))
}

check_shell "$local_dir/local.env" sh
check_shell "$local_dir/local.zsh" zsh
check_shell "$local_dir/local.bash" bash
check_shell "$local_dir/local.sh" bash

if [ -f "$local_dir/local.fish" ] && command -v fish >/dev/null 2>&1; then
  if ! fish --no-execute "$local_dir/local.fish" >/dev/null 2>&1; then
    fail "syntax error in $local_dir/local.fish"
  fi
  checks=$((checks + 1))
fi

if [ -f "$local_dir/local.ps1" ] && command -v pwsh >/dev/null 2>&1; then
  if ! DOTFILES_LOCAL_PS1="$local_dir/local.ps1" pwsh -NoProfile -Command \
    '$e = $null; [void][System.Management.Automation.Language.Parser]::ParseFile($env:DOTFILES_LOCAL_PS1, [ref]$null, [ref]$e); if ($e.Count -gt 0) { exit 1 }' \
    >/dev/null 2>&1; then
    fail "syntax error in $local_dir/local.ps1"
  fi
  checks=$((checks + 1))
fi

if [ -e "$local_dir/ghostty" ] && [ ! -d "$local_dir/ghostty" ]; then
  fail "$local_dir/ghostty is not a directory"
fi
if [ -e "$local_dir/wezterm" ] && [ ! -d "$local_dir/wezterm" ]; then
  fail "$local_dir/wezterm is not a directory"
fi
if [ -e "$local_dir/wezterm/secrets.lua" ]; then
  fail "$local_dir/wezterm/secrets.lua is not supported; store secrets in dot-secrets"
fi

ghostty_bin=$(command -v ghostty 2>/dev/null || true)
if [ -z "$ghostty_bin" ] && [ -x /Applications/Ghostty.app/Contents/MacOS/ghostty ]; then
  ghostty_bin=/Applications/Ghostty.app/Contents/MacOS/ghostty
fi
if [ -f "$local_dir/ghostty/99-local.conf" ] && [ -n "$ghostty_bin" ]; then
  tmp=$(mktemp "${TMPDIR:-/tmp}/dotfiles-local-ghostty.XXXXXX")
  printf 'config-file = %s\n' "$local_dir/ghostty/99-local.conf" >"$tmp"
  if ! "$ghostty_bin" +validate-config --config-file="$tmp" >/dev/null 2>&1; then
    fail "Ghostty rejected $local_dir/ghostty/99-local.conf"
  fi
  rm -f "$tmp"
  checks=$((checks + 1))
fi

if command -v luac >/dev/null 2>&1; then
  for lua_file in "$local_dir"/wezterm/*.lua; do
    [ -f "$lua_file" ] || continue
    if ! luac -p "$lua_file" >/dev/null 2>&1; then
      fail "Lua syntax error in $lua_file"
    fi
    checks=$((checks + 1))
  done
fi

if [ "$problems" -ne 0 ]; then
  printf 'local overrides: validation failed\n' >&2
  exit 1
fi

count=$(find "$local_dir" -type f 2>/dev/null | wc -l | tr -d ' ')
printf 'local overrides: OK (%s files, %s checks)\n' "$count" "$checks"
