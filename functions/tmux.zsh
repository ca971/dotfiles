#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        functions/tmux.zsh
# @description tmux lifecycle helpers. @repository
#              https://github.com/ca971/dotfiles.git @author ca971 @license
#              MIT
# @author      ca971
# @license     MIT
# @since       2026-12-16
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_FUNCTIONS_TMUX_LOADED:-}" ]] && return 0
readonly _ZSH_FUNCTIONS_TMUX_LOADED=1

# @description  Save the current tmux environment with resurrect, then stop the
#               server. Prefer this over a bare `tmux kill-server`.
function tks() {
  if (( $# > 0 )); then
    print -u2 "usage: tks"
    return 2
  fi

  if ! command tmux list-sessions >/dev/null 2>&1; then
    print -u2 "tks: no tmux server"
    return 1
  fi

  local save
  save=$(command tmux show-options -gqv @resurrect-save-script-path 2>/dev/null)
  if [[ -n "$save" && -x "$save" ]]; then
    command tmux run-shell "$save"
  fi

  command tmux kill-server
}
