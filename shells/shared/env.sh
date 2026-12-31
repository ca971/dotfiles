#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        shells/shared/env.sh
# @description Bash entry point for the generated shared environment.
#              definitions/env.toml is the single source of truth; the
#              generated fragment is produced by scripts/generate.py.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         shells/shared/env.generated.sh, definitions/env.toml
# ═══════════════════════════════════════════════════════════════════════════

# shellcheck disable=SC2034

if [[ -r "${BASH_SOURCE[0]%/*}/env.generated.sh" ]]; then
  # shellcheck source=env.generated.sh
  source "${BASH_SOURCE[0]%/*}/env.generated.sh"
fi

# dotfiles env vault — session cache written by `dot-secrets unlock` (0600, TTL).
if [ -n "${XDG_RUNTIME_DIR:-}" ]; then
  _dotfiles_secrets_cache="${XDG_RUNTIME_DIR}/dotfiles-secrets/env.sh"
elif [ -n "${TMPDIR:-}" ]; then
  _dotfiles_secrets_cache="${TMPDIR%/}/dotfiles-secrets-${UID}/env.sh"
else
  _dotfiles_secrets_cache="/tmp/dotfiles-secrets-${UID}/env.sh"
fi
# shellcheck disable=SC1090  # dynamic path (session cache)
[ -r "$_dotfiles_secrets_cache" ] && . "$_dotfiles_secrets_cache"
unset _dotfiles_secrets_cache

# Machine-local variables are applied after generated defaults so they win.
# Loaded after the vault so local.env can rely on vault variables (BTC_PREFIX…).
if [[ -r "${DOTFILES_DIR:-${HOME}/dev/src/github.com/ca971/dotfiles}/local/local.env" ]]; then
  source "${DOTFILES_DIR:-${HOME}/dev/src/github.com/ca971/dotfiles}/local/local.env"
fi

# NOTE: credentials are never exported at startup; use this lazy accessor.
github_token() {
  command -v gh >/dev/null 2>&1 && gh auth token 2>/dev/null
}
