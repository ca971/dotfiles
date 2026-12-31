#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/zsh/platform/freebsd.zsh
# @description FreeBSD-specific configuration: pkg aliases, clipboard and
#              common BSD utilities.
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         home/dot_config/zsh/core/01-platform.zsh
# ═══════════════════════════════════════════════════════════════════════════

# ── Guard ────────────────────────────────────────────────────────────────────
[[ -n "${_ZSH_PLATFORM_FREEBSD_LOADED:-}" ]] && return 0
readonly _ZSH_PLATFORM_FREEBSD_LOADED=1

[[ "$ZSH_PLATFORM" == "freebsd" ]] || return 0

log_debug "Loading FreeBSD platform configuration"

# ═══════════════════════════════════════════════════════════════════════════
# CLIPBOARD
# ═══════════════════════════════════════════════════════════════════════════

if (( $+commands[xclip] )); then
  alias pbcopy="xclip -selection clipboard"
  alias pbpaste="xclip -selection clipboard -o"
elif (( $+commands[xsel] )); then
  alias pbcopy="xsel --clipboard --input"
  alias pbpaste="xsel --clipboard --output"
fi

if (( $+commands[xdg-open] )); then
  alias open="xdg-open"
fi

# ═══════════════════════════════════════════════════════════════════════════
# PACKAGES — PKG(8)
# ═══════════════════════════════════════════════════════════════════════════

alias pkgup="sudo pkg update && sudo pkg upgrade"
alias pkginst="sudo pkg install"
alias pkgsearch="pkg search"
alias pkglist="pkg info"
alias pkgclean="sudo pkg clean"

# ═══════════════════════════════════════════════════════════════════════════
# SYSTEM
# ═══════════════════════════════════════════════════════════════════════════

alias osinfo="uname -a"

# @description  Show FreeBSD system information summary
# @return       void
function bsdinfo() {
  printf "\n  😈 FreeBSD System Info\n"
  printf "  ─────────────────────────────────\n"
  printf "  Release:   %s\n" "$(uname -r)"
  printf "  Arch:      %s\n" "$(uname -m)"
  printf "  Hostname:  %s\n" "$(hostname)"
  printf "  Uptime:    %s\n" "$(uptime)"
  printf "  ─────────────────────────────────\n\n"
}

log_debug "FreeBSD platform configured"
