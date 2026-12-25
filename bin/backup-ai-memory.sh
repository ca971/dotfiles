#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/backup-ai-memory.sh
# @description Create an encrypted, verified backup of shared AI memory,
#              skills, and active Codex/Hermes/Claude/DeepSeek Harness state.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         docs/AI-BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail
umask 077

# ═══════════════════════════════════════════════════════════════════════════
# MODULE DEFINITION
# ═══════════════════════════════════════════════════════════════════════════

home="${HOME:?}"
age_identity="${AGE_IDENTITY:-$home/.config/age/dotfiles-yubikey.txt}"

if [[ -n "${AI_BACKUP_DIR:-}" ]]; then
  backup_dir="$AI_BACKUP_DIR"
elif [[ -d "$home/Library/Mobile Documents/com~apple~CloudDocs" ]]; then
  backup_dir="$home/Library/Mobile Documents/com~apple~CloudDocs/Backups/dotfiles/ai-memory"
else
  backup_dir="$home/Backups/dotfiles/ai-memory"
fi

fail() {
  printf 'backup-ai-memory: %s\n' "$*" >&2
  exit 1
}

# ═══════════════════════════════════════════════════════════════════════════
# SOURCE SELECTION
# ═══════════════════════════════════════════════════════════════════════════
#
# Large tool installations, runtimes, caches, plugin checkouts, and logs are
# intentionally excluded. The archive keeps memory, configuration, skills, and
# the small state databases that hold history and goals.

includes=(
  ".dotfiles-v2-archive/config/ai"
  ".dotfiles-v2-archive/skills"
  ".codex"
  ".hermes"
  ".claude"
  ".claude.old"
  ".dsh"
)

existing=()
for path in "${includes[@]}"; do
  if [[ -e "$home/$path" || -L "$home/$path" ]]; then
    existing+=("$path")
  fi
done

if ((${#existing[@]} == 0)); then
  fail "no AI memory directories found under $home"
fi

# ═══════════════════════════════════════════════════════════════════════════
# ENCRYPTION
# ═══════════════════════════════════════════════════════════════════════════

[[ -f "$age_identity" ]] || fail "missing age identity: $age_identity"
command -v age >/dev/null 2>&1 || fail 'age is required'
command -v age-keygen >/dev/null 2>&1 || fail 'age-keygen is required'

# Post-quantum recipients: a YubiKey plugin identity uses <identity>.recipients
# (age1tagpq1…, hybrid ML-KEM-768 + P-256); a classic age identity falls back to
# age-keygen -y. age refuses to mix classic and post-quantum recipients.
if [[ -f "${age_identity}.recipients" ]]; then
  recipients=()
  while IFS= read -r recipient; do
    [[ -n "$recipient" ]] && recipients+=(-r "$recipient")
  done <"${age_identity}.recipients"
else
  recipients=(-r "$(age-keygen -y "$age_identity")")
fi

mkdir -p "$backup_dir"
stamp="$(date -u +%Y%m%dT%H%M%SZ)"
archive="$backup_dir/ai-memory-$stamp.tar.gz.age"
temporary_archive="$archive.tmp.$$"

cleanup() {
  rm -f -- "$temporary_archive"
}
trap cleanup EXIT

# ═══════════════════════════════════════════════════════════════════════════
# ARCHIVE AND VERIFICATION
# ═══════════════════════════════════════════════════════════════════════════

COPYFILE_DISABLE=1 tar -C "$home" -czf - \
  --exclude='.dotfiles-v2-archive/skills/__pycache__' \
  --exclude='.codex/plugins' \
  --exclude='.codex/computer-use' \
  --exclude='.codex/.tmp' \
  --exclude='.codex/vendor_imports' \
  --exclude='.codex/logs_2.sqlite*' \
  --exclude='.hermes/cache' \
  --exclude='.hermes/tools' \
  --exclude='.hermes/hermes-agent' \
  --exclude='.hermes/node' \
  --exclude='.hermes/lsp' \
  --exclude='.hermes/bin' \
  --exclude='.hermes/installs' \
  --exclude='.hermes/logs' \
  --exclude='.hermes/hermes-setup' \
  --exclude='.hermes/.disk_reserve' \
  --exclude='.hermes/models_dev_cache.json' \
  --exclude='.hermes/.env.bak-*' \
  --exclude='.hermes/config.yaml.bak-*' \
  --exclude='.claude/cache' \
  --exclude='.claude/plugins' \
  --exclude='.claude/downloads' \
  --exclude='.claude.old/cache' \
  --exclude='.claude.old/plugins' \
  --exclude='.claude.old/downloads' \
  --exclude='.dsh/.pnpm-store' \
  --exclude='.dsh/cache' \
  --exclude='.dsh/logs' \
  --exclude='.dsh/tools' \
  --exclude='.dsh/profiles/*/node_modules' \
  --exclude='.dsh/profiles/*/.plugin-manager/logs' \
  --exclude='*.sock' \
  "${existing[@]}" | age "${recipients[@]}" -o "$temporary_archive"

# The backup is only moved into place after a full decrypt-and-list pass.
if ! age -d -i "$age_identity" "$temporary_archive" | tar -tzf - >/dev/null; then
  fail 'encrypted backup failed verification'
fi

mv -- "$temporary_archive" "$archive"
chmod 600 "$archive"
trap - EXIT

printf 'AI backup written: %s\n' "$archive"
