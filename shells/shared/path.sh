#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        shells/shared/path.sh
# @description Single Source of Truth for PATH construction. POSIX sh —
#              sourced by zsh and bash. @version 1.0.0 =====================
#              =======================================================
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         shells/shared/env.sh
# ═══════════════════════════════════════════════════════════════════════════

# ── Smart PATH Manager ───────────────────────────────────────────────────────
# @description Adds a directory to PATH with duplicate prevention and
#              optional positioning (prepend/append).
# @usage _add_path "/my/path" [prepend|append]
_add_path() {
  # 1. Path normalization (removes trailing slash if present)
  # shellcheck disable=SC3043 # We know 'local' is supported in our target shells (Zsh/Bash)
  local _p="${1%/}"
  # shellcheck disable=SC3043 # We know 'local' is supported in our target shells (Zsh/Bash)
  local _pos="${2:-prepend}" # "prepend" by default to override system tools

  # 2. Guard clauses: exit if path is empty or not a directory
  [ -z "$_p" ] || [ ! -d "$_p" ] && return 1

  # 3. Intelligent duplicate detection
  # Uses POSIX-compliant case matching to avoid external dependencies
  case ":${PATH}:" in
    *":${_p}:"*)
      # If already present, either skip or force-move to the front
      [ "$_pos" = "prepend" ] || return 0

      # Remove existing occurrence to reposition it at the start
      PATH=$(echo "$PATH" | sed -e "s|:${_p}||g" -e "s|${_p}:||g")
      ;;
  esac

  # 4. Insert at the requested position
  if [ "$_pos" = "append" ]; then
    export PATH="${PATH% :}:${_p}"
  else
    export PATH="${_p}:${PATH%: }"
  fi
}

# ── 1. HOMEBREW FIRST ────────────────────────────────────────────────────────
#  NOTE: Crucial for the setup to find the right libraries
if [ -x "/opt/homebrew/bin/brew" ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [ -x "/usr/local/bin/brew" ]; then
  eval "$(/usr/local/bin/brew shellenv)"
elif [ -d "/home/linuxbrew/.linuxbrew" ]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

# ── 2. MISE (Immediate activation) ───────────────────────────────────────────
#  NOTE: By enabling MISE here, all tools (eza, ruby, node) will be available for use.
#  path.sh is POSIX and shared between zsh and bash, so detect the current shell
#  rather than hardcoding "zsh" (which would emit zsh syntax into bash).
if command -v mise >/dev/null 2>&1; then
  if [ -n "${ZSH_VERSION:-}" ]; then
    eval "$(mise activate zsh)"
  elif [ -n "${BASH_VERSION:-}" ]; then
    eval "$(mise activate bash)"
  fi
fi

# ── 3. Personal tools ────────────────────────────────────────────────────────
_add_path "${DEV_HOME}/tools/bin"
_add_path "${HOME}/.local/bin"
_add_path "${DOTFILES_DIR:-${HOME}/dotfiles}/bin"
_add_path "${DOTFILES_DIR:-${HOME}/dotfiles}/config/git/bin"
_add_path "${HOME}/bin"

# ── 4. Language runtimes (Gems, Cargo, Npm, etc...) ───────────────────────────────
_add_path "${XDG_DATA_HOME:-${HOME}/.local/share}/cargo/bin"
_add_path "${XDG_DATA_HOME:-${HOME}/.local/share}/go/bin"
_add_path "${XDG_DATA_HOME:-${HOME}/.local/share}/gem/bin"
_add_path "${XDG_DATA_HOME:-${HOME}/.local/share}/pnpm/bin"

if command -v ruby >/dev/null 2>&1; then
  _add_path "$(ruby -e 'print Gem.user_dir' 2>/dev/null)/bin"
fi

_add_path "${XDG_DATA_HOME}/mix/escripts"

# ── 5. AI tools (Opencode, lmstudio, etc...) ─────────────────────────────────
_add_path "${HOME}/.opencode/bin" prepend
_add_path "${HOME}/.lmstudio/bin"

# Keep Homebrew's current mise ahead of the legacy ~/.local/bin/mise that
# may still exist from older installations. zsh uses the same precedence.
if [ -n "${HOMEBREW_PREFIX:-}" ]; then
  _add_path "${HOMEBREW_PREFIX}/bin"
fi

# ── View PATH as a numbered list ─────────────────────────────────────────────
#  NOTE: Uses 'nl' for numbering and 'uniq' to spot redundant entries
alias show_path='echo $PATH | tr ":" "\n" | uniq | nl'

unset -f _add_path
