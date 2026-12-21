#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/starship.zsh
# @description Zsh integration for Starship.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_STARSHIP_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_STARSHIP_LOADED=1

local _starship_bin=""
if has "starship"; then _starship_bin="starship"
elif [[ -x "${HOMEBREW_PREFIX:-/opt/homebrew}/bin/starship" ]]; then _starship_bin="${HOMEBREW_PREFIX:-/opt/homebrew}/bin/starship"
elif [[ -x "${HOME}/.local/bin/starship" ]]; then _starship_bin="${HOME}/.local/bin/starship"
elif [[ -x "${CARGO_HOME:-${HOME}/.cargo}/bin/starship" ]]; then _starship_bin="${CARGO_HOME:-${HOME}/.cargo}/bin/starship"
fi
[[ -z "$_starship_bin" ]] && return 0
log_debug "Configuring starship"


if [[ -z "${STARSHIP_CONFIG:-}" && -r "${DOTFILES_DIR}/themes/starship-selector.sh" ]]; then
  source "${DOTFILES_DIR}/themes/starship-selector.sh"
fi

_starship_bin="$(command -v "$_starship_bin" 2>/dev/null || print -r -- "$_starship_bin")"
local _starship_cache="${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}/starship-init.zsh"
_dotfiles_cached_init "$_starship_cache" "$_starship_bin" "$_starship_bin" init zsh || true
unset _starship_cache

case "${ZSH_TERMINAL:-}" in
  ghostty|wezterm|kitty|iterm|alacritty|xterm*|tmux)
    autoload -Uz add-zsh-hook
    add-zsh-hook precmd  _set_terminal_title_precmd
    add-zsh-hook preexec _set_terminal_title_preexec ;;
esac
function _set_terminal_title_precmd() {
  local title="${PWD/#$HOME/~}"
  if [[ -n "${SSH_CONNECTION:-}${SSH_CLIENT:-}${SSH_TTY:-}${MOSH_CLIENT_PID:-}${MOSH_SERVER_NETWORK_TMOUT:-}${MOSH_SERVER_SIGNAL_TMOUT:-}" ]]; then
    title="${USER}@${HOST%%.*}: ${title}"
  fi
  printf '\033]0;%s\007' "$title"
}
function _set_terminal_title_preexec() {
  local t="$1"
  (( ${#t} > 50 )) && t="${t:0:47}..."
  if [[ -n "${SSH_CONNECTION:-}${SSH_CLIENT:-}${SSH_TTY:-}${MOSH_CLIENT_PID:-}${MOSH_SERVER_NETWORK_TMOUT:-}${MOSH_SERVER_SIGNAL_TMOUT:-}" ]]; then
    t="${USER}@${HOST%%.*}: ${t}"
  fi
  printf '\033]0;%s\007' "$t"
}

function starship-explain()  { "$_starship_bin" explain; }
function starship-timings()  { "$_starship_bin" timings; }
function starship-edit()     { "${EDITOR:-nvim}" "$STARSHIP_CONFIG"; }

unset _starship_bin
log_debug "starship configured"
