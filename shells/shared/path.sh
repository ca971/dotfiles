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
      if ! _dotfiles_path_has "$_dir" "${_new[@]}"; then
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

  _candidates+=(
    "${DEV_HOME:-$HOME/dev}/tools/bin"
    "${DOTFILES_DIR:-$HOME/dotfiles}/bin"
    "${HOME}/bin"
    "${XDG_DATA_HOME:-$HOME/.local/share}/mise/shims"
  )
  if [[ -n "$_brew" ]]; then
    _candidates+=(
      "$_brew/opt/make/libexec/gnubin"
      "$_brew/opt/grep/libexec/gnubin"
      "$_brew/opt/findutils/libexec/gnubin"
      "$_brew/opt/gnu-sed/libexec/gnubin"
      "$_brew/opt/coreutils/libexec/gnubin"
      "$_brew/opt/gnu-tar/libexec/gnubin"
      "$_brew/opt/gawk/libexec/gnubin"
      "$_brew/bin"
      "$_brew/sbin"
    )
  fi
  _candidates+=(
    "${XDG_BIN_HOME:-$HOME/.local/bin}"
    "${CARGO_HOME:-$HOME/.cargo}/bin"
    "${GOPATH:-$HOME/go}/bin"
    "${XDG_DATA_HOME:-$HOME/.local/share}/gem/bin"
    "${XDG_DATA_HOME:-$HOME/.local/share}/pnpm/bin"
    "${XDG_DATA_HOME:-$HOME/.local/share}/mix/escripts"
    "${BUN_INSTALL:-$HOME/.bun}/bin"
    "${HOME}/.opencode/bin"
    "${XDG_DATA_HOME:-$HOME/.local/share}/zinit/polaris/bin"
    "${HOME}/.nix-profile/bin"
    "/nix/var/nix/profiles/default/bin"
    "/run/current-system/sw/bin"
    "/etc/profiles/per-user/${USER}/bin"
    "${XDG_STATE_HOME:-$HOME/.local/state}/nix/profile/bin"
    "/home/linuxbrew/.linuxbrew/bin"
    "/home/linuxbrew/.linuxbrew/sbin"
    "${XDG_DATA_HOME:-$HOME/.local/share}/flatpak/exports/bin"
    "/var/lib/flatpak/exports/bin"
    "/snap/bin"
    "/usr/local/sbin"
    "/usr/local/bin"
    "/System/Cryptexes/App/usr/bin"
    "/usr/bin"
    "/bin"
    "/usr/sbin"
    "/sbin"
  )

  for _dir in "${_candidates[@]}"; do
    [[ -n "$_dir" && "$_dir" == /* && -d "$_dir" ]] || continue
    [[ "$_dir" == "/" ]] || _dir="${_dir%/}"
    if ! _dotfiles_path_has "$_dir" "${_new[@]}"; then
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
      if ! _dotfiles_path_has "$_dir" "${_new[@]}"; then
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
