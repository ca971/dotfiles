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
zmodload -F zsh/stat b:zstat 2>/dev/null || true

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
# On macOS /home is an automounter: probing /home/linuxbrew costs ~15 ms per
# candidate. Only probe the Linuxbrew paths on platforms where they can exist.
[[ "$OSTYPE" == darwin* ]] || _dotfiles_add_path "/home/linuxbrew/.linuxbrew/bin"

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

# @description Remove empty, relative, missing and duplicate PATH entries in
#              place. Keeps the current order and the unknown system entries.
_dotfiles_path_clean() {
  emulate -L zsh
  local _dir
  local -a _clean=()
  for _dir in "${path[@]}"; do
    [[ -n "$_dir" && "$_dir" == /* && -d "$_dir" ]] || continue
    [[ "$_dir" == "/" ]] || _dir="${_dir%/}"
    if (( ${ZSH_IS_ROOT:-0} )); then
      case "$_dir" in
        /usr/* | /bin* | /sbin*) ;;
        *)
          local -a _st
          if ! zstat -A _st +mode -- "$_dir" 2>/dev/null; then
            continue
          fi
          (( (_st[1] & 8#002) == 0 )) || continue
          ;;
      esac
    fi
    (( ${_clean[(Ie)$_dir]} )) && continue
    _clean+=("$_dir")
  done
  path=("${_clean[@]}")
  typeset -gU path
}

# @description Rebuild PATH with a stable precedence: user scripts, mise
#              shims, Homebrew/GNU tools, user tool directories, runtimes,
#              Nix, Linux application exports, then OS/system entries.
_dotfiles_path_rebuild() {
  emulate -L zsh
  local -a _current=("${path[@]}") _out=()
  local _dir _brew="${HOMEBREW_PREFIX:-}"
  if [[ -z "$_brew" ]]; then
    if [[ -d /opt/homebrew ]]; then
      _brew=/opt/homebrew
    elif [[ -d /home/linuxbrew/.linuxbrew ]]; then
      _brew=/home/linuxbrew/.linuxbrew
    elif [[ -d /usr/local/Homebrew ]]; then
      _brew=/usr/local
    fi
  fi

  local _dotfiles_brew_prefix="$_brew"
  local _candidate_file="${DOTFILES_DIR:-$HOME/dotfiles}/shells/shared/path-candidates.sh"
  local -a _prefix=()
  if [[ -r "$_candidate_file" ]]; then
    source "$_candidate_file"
    _prefix=("${_DOTFILES_PATH_CANDIDATES[@]}")
  fi

  for _dir in "${_prefix[@]}"; do
    # Skip before the -d probe: on macOS /home is an automounter and the
    # probe itself costs ~15 ms per Linuxbrew candidate.
    [[ "$OSTYPE" == darwin* && "$_dir" == /home/linuxbrew/* ]] && continue
    [[ -n "$_dir" && "$_dir" == /* && -d "$_dir" ]] || continue
    [[ "$_dir" == "/" ]] || _dir="${_dir%/}"
    (( ${_out[(Ie)$_dir]} )) && continue
    _out+=("$_dir")
  done
  for _dir in "${_current[@]}"; do
    [[ "$OSTYPE" == darwin* && "$_dir" == /home/linuxbrew/* ]] && continue
    [[ -n "$_dir" && "$_dir" == /* && -d "$_dir" ]] || continue
    [[ "$_dir" == "/" ]] || _dir="${_dir%/}"
    (( ${_out[(Ie)$_dir]} )) && continue
    _out+=("$_dir")
  done

  path=("${_out[@]}")
  typeset -gU path
  _dotfiles_path_clean
}

alias show_path='pathshow'
