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

# Machine-local variables are applied after generated defaults so they win.
if [[ -r "${DOTFILES_DIR:-${HOME}/dotfiles}/local/local.env" ]]; then
  source "${DOTFILES_DIR:-${HOME}/dotfiles}/local/local.env"
fi

# NOTE: credentials are never exported at startup; use this lazy accessor.
github_token() {
  command -v gh >/dev/null 2>&1 && gh auth token 2>/dev/null
}
