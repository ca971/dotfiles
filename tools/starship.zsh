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
if (( $+commands[starship] )); then _starship_bin="starship"
elif [[ -x "${HOMEBREW_PREFIX:-/opt/homebrew}/bin/starship" ]]; then _starship_bin="${HOMEBREW_PREFIX:-/opt/homebrew}/bin/starship"
elif [[ -x "${HOME}/.local/bin/starship" ]]; then _starship_bin="${HOME}/.local/bin/starship"
elif [[ -x "${CARGO_HOME:-${HOME}/.cargo}/bin/starship" ]]; then _starship_bin="${CARGO_HOME:-${HOME}/.cargo}/bin/starship"
fi
[[ -z "$_starship_bin" ]] && return 0
log_debug "Configuring starship"

# Starship refuses to render under TERM=dumb and prints an error on every
# prompt. Keep a plain prompt for those non-TTY/dumb contexts instead.
if [[ "${TERM:-}" == "dumb" ]]; then
  PS1='%n@%m:%~ %# '
  unset _starship_bin
  return 0
fi


if [[ -z "${STARSHIP_CONFIG:-}" && -r "${DOTFILES_DIR}/themes/starship-selector.sh" ]]; then
  source "${DOTFILES_DIR}/themes/starship-selector.sh"
fi

if [[ "$_starship_bin" != /* ]]; then
  _starship_bin="${commands[$_starship_bin]:-$_starship_bin}"
fi

# Cache the generated init but strip its `PROMPT2="$(starship prompt
# --continuation)"` line: that fork costs ~9 ms on every shell. Store the
# continuation prompt in a sidecar and read it with zsh's fork-free $(<file).
local _starship_cache="${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}/starship-init.zsh"
local _starship_cont="${_starship_cache%.zsh}-continuation.txt"
local _starship_stamp="${_starship_cache}.stamp"
local _starship_refresh=0
[[ -s "$_starship_cache" && -s "$_starship_cont" ]] || _starship_refresh=1
[[ "$_starship_bin" -nt "$_starship_cache" ]] && _starship_refresh=1
if [[ -r "$_starship_stamp" ]]; then
  [[ "$(<"$_starship_stamp")" != "$_starship_bin" ]] && _starship_refresh=1
else
  _starship_refresh=1
fi

if (( _starship_refresh )); then
  local _starship_tmp="${_starship_cache}.tmp.$$"
  if "$_starship_bin" init zsh 2>/dev/null | grep -v '^PROMPT2=' >| "$_starship_tmp"; then
    "$_starship_bin" prompt --continuation >| "$_starship_cont" 2>/dev/null
    mv -f -- "$_starship_tmp" "$_starship_cache" || rm -f -- "$_starship_tmp"
    print -r -- "$_starship_bin" >| "$_starship_stamp" 2>/dev/null || true
    zcompile "$_starship_cache" 2>/dev/null || true
  else
    rm -f -- "$_starship_tmp"
  fi
fi

source "$_starship_cache" 2>/dev/null
[[ -r "$_starship_cont" ]] && PROMPT2="$(<"$_starship_cont")"
unset _starship_cache _starship_cont _starship_stamp _starship_refresh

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
