#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/zsh/platform/netbsd.zsh
# @description NetBSD-specific configuration: pkgin aliases and common BSD
#              utilities.
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         home/dot_config/zsh/core/01-platform.zsh
# ═══════════════════════════════════════════════════════════════════════════

# ── Guard ────────────────────────────────────────────────────────────────────
[[ -n "${_ZSH_PLATFORM_NETBSD_LOADED:-}" ]] && return 0
readonly _ZSH_PLATFORM_NETBSD_LOADED=1

[[ "$ZSH_PLATFORM" == "netbsd" ]] || return 0

log_debug "Loading NetBSD platform configuration"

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

# ═══════════════════════════════════════════════════════════════════════════
# PACKAGES — PKGIN(1) (pkgsrc)
# ═══════════════════════════════════════════════════════════════════════════

alias pkgup="sudo pkgin update && sudo pkgin upgrade"
alias pkginst="sudo pkgin install"
alias pkgsearch="pkgin search"
alias pkglist="pkgin list"

# ═══════════════════════════════════════════════════════════════════════════
# SYSTEM
# ═══════════════════════════════════════════════════════════════════════════

alias osinfo="uname -a"

# @description  Show NetBSD system information summary
# @return       void
function bsdinfo() {
  printf "\n  🚩 NetBSD System Info\n"
  printf "  ─────────────────────────────────\n"
  printf "  Release:   %s\n" "$(uname -r)"
  printf "  Arch:      %s\n" "$(uname -m)"
  printf "  Hostname:  %s\n" "$(hostname)"
  printf "  Uptime:    %s\n" "$(uptime)"
  printf "  ─────────────────────────────────\n\n"
}

log_debug "NetBSD platform configured"
