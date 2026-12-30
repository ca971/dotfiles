#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/audit-local-permissions.sh
# @description Verify that gitignored local overrides and private Git identity
#              files are not group- or world-readable.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         AGENTS.md, justfile
# ═══════════════════════════════════════════════════════════════════════════

set -eu

# ═══════════════════════════════════════════════════════════════════════════
# MODULE DEFINITION
# ═══════════════════════════════════════════════════════════════════════════

repo_dir=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
local_dir="${DOTFILES_LOCAL_DIR:-$repo_dir/local}"
git_dir="${DOTFILES_GIT_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/git}"
problems=0

# ═══════════════════════════════════════════════════════════════════════════
# PERMISSION CHECKS
# ═══════════════════════════════════════════════════════════════════════════

mode_of() {
  if stat -c '%a' "$1" >/dev/null 2>&1; then
    stat -c '%a' "$1"
  else
    stat -f '%Lp' "$1"
  fi
}

check_file() {
  target=$1
  [ -e "$target" ] || return 0
  mode=$(mode_of "$target")
  case "$mode" in
    400 | 600) ;;
    *)
      printf 'insecure file mode %s: %s\n' "$mode" "$target" >&2
      problems=1
      ;;
  esac
}

check_local_tree() {
  [ -d "$local_dir" ] || return 0

  mode=$(mode_of "$local_dir")
  if [ "$mode" != "700" ]; then
    printf 'insecure directory mode %s: %s\n' "$mode" "$local_dir" >&2
    problems=1
  fi

  list_file=$(mktemp "${TMPDIR:-/tmp}/dotfiles-local-audit.XXXXXX")
  find "$local_dir" -mindepth 1 -print >"$list_file"
  while IFS= read -r target; do
    if [ -d "$target" ]; then
      mode=$(mode_of "$target")
      if [ "$mode" != "700" ]; then
        printf 'insecure directory mode %s: %s\n' "$mode" "$target" >&2
        problems=1
      fi
    elif [ -f "$target" ]; then
      check_file "$target"
    else
      printf 'unsupported entry in local overrides: %s\n' "$target" >&2
      problems=1
    fi
  done <"$list_file"
  rm -f "$list_file"
}

# ═══════════════════════════════════════════════════════════════════════════
# ENTRY POINT
# ═══════════════════════════════════════════════════════════════════════════

check_local_tree
check_file "$git_dir/local.gitconfig"
check_file "$git_dir/work.gitconfig"

if [ "$problems" -ne 0 ]; then
  exit 1
fi

printf 'local permissions: ok\n'
