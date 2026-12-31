#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/zsh/platform/openbsd.zsh
# @description OpenBSD-specific configuration: pkg_add aliases, doas and
#              common BSD utilities.
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         home/dot_config/zsh/core/01-platform.zsh
# ═══════════════════════════════════════════════════════════════════════════

# ── Guard ────────────────────────────────────────────────────────────────────
[[ -n "${_ZSH_PLATFORM_OPENBSD_LOADED:-}" ]] && return 0
readonly _ZSH_PLATFORM_OPENBSD_LOADED=1

[[ "$ZSH_PLATFORM" == "openbsd" ]] || return 0

log_debug "Loading OpenBSD platform configuration"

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
# PACKAGES — PKG_ADD(1)
# ═══════════════════════════════════════════════════════════════════════════

if (( $+commands[doas] )); then
  alias pkgup="doas pkg_add -u"
  alias pkginst="doas pkg_add"
else
  alias pkgup="sudo pkg_add -u"
  alias pkginst="sudo pkg_add"
fi
alias pkgsearch="pkg_info -Q"
alias pkglist="pkg_info"

# ═══════════════════════════════════════════════════════════════════════════
# SYSTEM
# ═══════════════════════════════════════════════════════════════════════════

alias osinfo="uname -a"

# @description  Show OpenBSD system information summary
# @return       void
function bsdinfo() {
  printf "\n  🐡 OpenBSD System Info\n"
  printf "  ─────────────────────────────────\n"
  printf "  Release:   %s\n" "$(uname -r)"
  printf "  Arch:      %s\n" "$(uname -m)"
  printf "  Hostname:  %s\n" "$(hostname)"
  printf "  Uptime:    %s\n" "$(uptime)"
  printf "  ─────────────────────────────────\n\n"
}

log_debug "OpenBSD platform configured"
