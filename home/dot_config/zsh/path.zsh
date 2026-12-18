#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/zsh/path.zsh
# @description Interactive PATH construction for zsh using mise shims and
#              local tool directories.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

# Interactive PATH additions. Mise is used through shims, not `mise activate`.

typeset -gU path

_dotfiles_add_path() {
  local dir="$1"
  [[ -d "$dir" ]] || return 0
  if (( ${path[(Ie)$dir]} == 0 )); then
    path=("$dir" $path)
  fi
}

_dotfiles_add_path "/opt/homebrew/bin"
_dotfiles_add_path "/opt/homebrew/sbin"
_dotfiles_add_path "/usr/local/bin"
_dotfiles_add_path "/usr/local/sbin"
_dotfiles_add_path "/home/linuxbrew/.linuxbrew/bin"

_dotfiles_add_path "${DEV_HOME:-$HOME/dev}/tools/bin"
_dotfiles_add_path "${HOME}/.local/bin"
_dotfiles_add_path "${DOTFILES_DIR:-$HOME/dotfiles}/bin"
_dotfiles_add_path "${HOME}/bin"

_dotfiles_add_path "${CARGO_HOME:-$HOME/.cargo}/bin"
_dotfiles_add_path "${GOPATH:-$HOME/go}/bin"
_dotfiles_add_path "${XDG_DATA_HOME}/gem/bin"
_dotfiles_add_path "${XDG_DATA_HOME}/pnpm/bin"
_dotfiles_add_path "${XDG_DATA_HOME}/mix/escripts"

_dotfiles_add_path "${HOME}/.opencode/bin"
_dotfiles_add_path "${HOME}/.lmstudio/bin"

if (( ${+commands[ruby]} )); then
  _ruby_bin="${commands[ruby]}"
  _ruby_cache="${ZSH_CACHE_DIR:-${XDG_CACHE_HOME:-${HOME}/.cache}/zsh}/ruby-user-dir"
  if [[ ! -s "$_ruby_cache" || "$_ruby_bin" -nt "$_ruby_cache" ]]; then
    mkdir -p "${_ruby_cache:h}" 2>/dev/null
    if "$_ruby_bin" -e 'print Gem.user_dir' >| "${_ruby_cache}.tmp.$$" 2>/dev/null; then
      mv -f "${_ruby_cache}.tmp.$$" "$_ruby_cache"
    else
      rm -f "${_ruby_cache}.tmp.$$"
    fi
  fi
  if [[ -s "$_ruby_cache" ]]; then
    _ruby_user_dir="$(<"$_ruby_cache")"
    [[ -n "$_ruby_user_dir" ]] && _dotfiles_add_path "${_ruby_user_dir}/bin"
  fi
  unset _ruby_bin _ruby_cache _ruby_user_dir
fi

unset -f _dotfiles_add_path
