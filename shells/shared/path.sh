#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        shells/shared/path.sh
# @description Ordered Bash PATH construction. Mise is exposed through its
#              shims so PATH stays short and deterministic.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         shells/shared/env.sh
# ═══════════════════════════════════════════════════════════════════════════

# ── Homebrew environment ─────────────────────────────────────────────────────
if [ -x "/opt/homebrew/bin/brew" ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [ -x "/usr/local/bin/brew" ]; then
  eval "$(/usr/local/bin/brew shellenv)"
elif [ -x "/home/linuxbrew/.linuxbrew/bin/brew" ]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

_dotfiles_path_has() {
  local _needle="$1" _item
  shift
  for _item in "$@"; do
    [[ "$_item" == "$_needle" ]] && return 0
  done
  return 1
}

# @description Remove empty, relative, missing and duplicate entries while
#              keeping the current order.
_dotfiles_path_clean() {
  local _dir _rest="${PATH-}"
  local -a _new=()
  while :; do
    case "$_rest" in
      *:*)
        _dir="${_rest%%:*}"
        _rest="${_rest#*:}"
        ;;
      *)
        _dir="$_rest"
        _rest=""
        ;;
    esac
    if [[ -n "$_dir" && "$_dir" == /* && -d "$_dir" ]]; then
      [[ "$_dir" == "/" ]] || _dir="${_dir%/}"
      if ! _dotfiles_path_has "$_dir" ${_new[@]+"${_new[@]}"}; then
        _new+=("$_dir")
      fi
    fi
    [[ -n "$_rest" ]] || break
  done
  local IFS=:
  PATH="${_new[*]}"
  export PATH
  hash -r 2>/dev/null || true
}

# @description Rebuild PATH in the same priority order as zsh: user scripts,
#              mise shims, Homebrew/GNU, user tool directories, runtimes,
#              Nix, Linux exports and system directories.
_dotfiles_path_rebuild() {
  local -a _candidates=() _new=()
  local _dir _rest="${PATH-}" _brew="${HOMEBREW_PREFIX:-}"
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
  local _candidate_file="${DOTFILES_DIR:-$HOME/dev/src/github.com/ca971/dotfiles}/shells/shared/path-candidates.sh"
  if [[ -r "$_candidate_file" ]]; then
    # shellcheck source=path-candidates.sh
    source "$_candidate_file"
    _candidates=("${_DOTFILES_PATH_CANDIDATES[@]}")
  fi

  for _dir in ${_candidates[@]+"${_candidates[@]}"}; do
    [[ -n "$_dir" && "$_dir" == /* && -d "$_dir" ]] || continue
    [[ "$_dir" == "/" ]] || _dir="${_dir%/}"
    if ! _dotfiles_path_has "$_dir" ${_new[@]+"${_new[@]}"}; then
      _new+=("$_dir")
    fi
  done

  while :; do
    case "$_rest" in
      *:*)
        _dir="${_rest%%:*}"
        _rest="${_rest#*:}"
        ;;
      *)
        _dir="$_rest"
        _rest=""
        ;;
    esac
    if [[ -n "$_dir" && "$_dir" == /* && -d "$_dir" ]]; then
      [[ "$_dir" == "/" ]] || _dir="${_dir%/}"
      if ! _dotfiles_path_has "$_dir" ${_new[@]+"${_new[@]}"}; then
        _new+=("$_dir")
      fi
    fi
    [[ -n "$_rest" ]] || break
  done

  local IFS=:
  PATH="${_new[*]}"
  export PATH
  hash -r 2>/dev/null || true
}

alias show_path='pathshow'
