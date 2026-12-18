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

if command -v ruby >/dev/null 2>&1; then
  local _ruby_user_dir
  _ruby_user_dir="$(ruby -e 'print Gem.user_dir' 2>/dev/null)" || _ruby_user_dir=""
  [[ -n "$_ruby_user_dir" ]] && _dotfiles_add_path "${_ruby_user_dir}/bin"
  unset _ruby_user_dir
fi

unset -f _dotfiles_add_path
