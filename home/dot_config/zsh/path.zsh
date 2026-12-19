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
  local -a _prefix=() _current=("${path[@]}") _out=()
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

  _prefix+=(
    "${DEV_HOME:-$HOME/dev}/tools/bin"
    "${DOTFILES_DIR:-$HOME/dotfiles}/bin"
    "${HOME}/bin"
    "${XDG_DATA_HOME:-$HOME/.local/share}/mise/shims"
  )
  if [[ -n "$_brew" ]]; then
    _prefix+=(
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
  _prefix+=(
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

  for _dir in "${_prefix[@]}"; do
    [[ -n "$_dir" && "$_dir" == /* && -d "$_dir" ]] || continue
    [[ "$_dir" == "/" ]] || _dir="${_dir%/}"
    (( ${_out[(Ie)$_dir]} )) && continue
    _out+=("$_dir")
  done
  for _dir in "${_current[@]}"; do
    [[ -n "$_dir" && "$_dir" == /* && -d "$_dir" ]] || continue
    [[ "$_dir" == "/" ]] || _dir="${_dir%/}"
    (( ${_out[(Ie)$_dir]} )) && continue
    _out+=("$_dir")
  done

  path=("${_out[@]}")
  typeset -gU path
}

alias show_path='pathshow'
