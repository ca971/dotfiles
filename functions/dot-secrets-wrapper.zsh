#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        functions/dot-secrets-wrapper.zsh
# @description zsh wrapper for dot-secrets: after a successful unlock (or
#              edit) the vault variables are loaded into the current shell
#              without a manual eval.
# @author      ca971
# @license     MIT
# @since       2026-12-29
# @see         home/dot_local/bin/executable_dot-secrets, docs/SECRETS.md
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_DOT_SECRETS_WRAPPER_LOADED:-}" ]] && return 0
readonly _ZSH_DOT_SECRETS_WRAPPER_LOADED=1

# @description  dot-secrets wrapper. Runs the CLI, and after a successful
#               unlock/edit loads the vault variables into the current shell
#               (the cache is otherwise only read at shell startup).
# @param  $@    mixed  dot-secrets arguments
# @return       The CLI exit status
function dot-secrets() {
  DOTFILES_SECRETS_AUTOEXPORT=1 command dot-secrets "$@"
  local rc=$?
  if (( rc == 0 )) && [[ "${1:-}" == unlock || "${1:-}" == edit ]]; then
    local exported
    exported="$(command dot-secrets export --shell zsh 2>/dev/null)" || return $rc
    eval "$exported"
    print -ru2 -- 'dot-secrets: loaded into this shell'
  fi
  return $rc
}
