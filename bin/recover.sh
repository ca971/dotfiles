#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/recover.sh
# @description Guided restore of the local overrides and AI config/state from
#              pCloud using the recovery identity.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         bin/backup-drill.sh, docs/QUICKSTART.md, docs/BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail
umask 077

home="${HOME:?}"
script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
repo="${DOTFILES_DIR:-$home/dev/src/github.com/ca971/dotfiles}"
dry_run=0
with_secrets=0
force=0
apply=0
local_target="$repo/local"
ai_target="$home"
identity="${AGE_IDENTITY:-}"

if [[ -z "$identity" ]]; then
  if [[ -f "$home/.config/age/dotfiles-recovery.txt" ]]; then
    identity="$home/.config/age/dotfiles-recovery.txt"
  else
    identity="$home/.config/age/dotfiles-yubikey.txt"
  fi
fi

fail() {
  printf 'recover: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'USAGE'
Usage: recover.sh [options]

  --dry-run             print the restore commands without writing anything
  --with-secrets        also restore AI harness secrets
  --force               allow restoring over existing local/AI paths
  --apply               run just apply and just doctor after the restores
  --local-target DIR    local overrides destination (default: $DOTFILES_DIR/local)
  --target DIR          AI config/state destination (default: $HOME)
  --identity FILE       age identity (default: recovery key, else YubiKey)
  -h, --help            show this help
USAGE
}

while (($#)); do
  case "$1" in
    --dry-run)
      dry_run=1
      shift
      ;;
    --with-secrets)
      with_secrets=1
      shift
      ;;
    --force)
      force=1
      shift
      ;;
    --apply)
      apply=1
      shift
      ;;
    --local-target)
      [[ $# -ge 2 ]] || fail '--local-target needs a path'
      local_target="$2"
      shift 2
      ;;
    --target)
      [[ $# -ge 2 ]] || fail '--target needs a path'
      ai_target="$2"
      shift 2
      ;;
    --identity)
      [[ $# -ge 2 ]] || fail '--identity needs a path'
      identity="$2"
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      fail "unknown argument: $1 (try --help)"
      ;;
  esac
done

[[ -d "$repo" ]] || fail "missing dotfiles repository: $repo"
[[ -f "$identity" ]] || fail "missing age identity: $identity"
[[ -x "$repo/bin/restore-local-overrides.sh" ]] ||
  fail "missing $repo/bin/restore-local-overrides.sh"
[[ -x "$repo/bin/backup-ai-memory.sh" ]] ||
  fail "missing $repo/bin/backup-ai-memory.sh"

local_args=(--target "$local_target")
((force)) && local_args+=(--force)

ai_args=(restore --target "$ai_target")
((with_secrets)) && ai_args+=(--with-secrets)
((force)) && ai_args+=(--force)

printf 'recover: repository  %s\n' "$repo"
printf 'recover: identity    %s\n' "$identity"
printf 'recover: local/      %s\n' "$local_target"
printf 'recover: AI target   %s%s\n' "$ai_target" "$( ((with_secrets)) && printf ' (+secrets)' || true)"

if ((dry_run)); then
  printf 'recover: would run:\n'
  printf '  AGE_IDENTITY=%q %q' "$identity" "$repo/bin/restore-local-overrides.sh"
  printf ' %q' "${local_args[@]}"
  printf '\n'
  printf '  AGE_IDENTITY=%q %q' "$identity" "$repo/bin/backup-ai-memory.sh"
  printf ' %q' "${ai_args[@]}"
  printf '\n'
  ((apply)) && printf '  (cd %q && just apply && just doctor)\n' "$repo"
  printf 'recover: dry-run; nothing changed\n'
  exit 0
fi

local_rc=0
ai_rc=0
if ! AGE_IDENTITY="$identity" "$repo/bin/restore-local-overrides.sh" "${local_args[@]}"; then
  local_rc=1
fi
if ! AGE_IDENTITY="$identity" "$repo/bin/backup-ai-memory.sh" "${ai_args[@]}"; then
  ai_rc=1
fi

if ((local_rc != 0 || ai_rc != 0)); then
  printf 'recover: FAILED (local=%s ai=%s)\n' "$local_rc" "$ai_rc" >&2
  if [[ -x "$repo/bin/backup-alert.sh" ]]; then
    "$repo/bin/backup-alert.sh" "recovery failed (local=$local_rc ai=$ai_rc)" || true
  elif [[ -x "$script_dir/backup-alert.sh" ]]; then
    "$script_dir/backup-alert.sh" "recovery failed (local=$local_rc ai=$ai_rc)" || true
  fi
  exit 1
fi

if ((apply)); then
  (cd "$repo" && just apply) || fail 'just apply failed after restore'
  (cd "$repo" && just doctor) || fail 'just doctor failed after restore'
fi

printf 'recover: OK (local overrides and AI config/state restored)\n'
if ((! apply)); then
  printf 'recover: next: cd %s && just apply && just doctor\n' "$repo"
fi
