#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/dust.zsh
# @description Zsh integration for dust.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_DUST_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_DUST_LOADED=1

(( $+commands[dust] )) || return 0
log_debug "Configuring dust"


if (( $+commands[duf] )); then alias df="duf"; fi
if (( $+commands[dfc] )); then alias dfc="dfc -T -W -w"; fi

# ── Functions ────────────────────────────────────────────────────────────────
function disk-usage()   { dust -d "${2:-3}" "${1:-.}"; }
function disk-biggest() { local dir="${1:-.}" count="${2:-20}"; (( $+commands[fd] )) && fd --type f . "$dir" --exec-batch ls -lhS {} + 2>/dev/null | sort -k5 -h -r | head -"$count" || find "$dir" -type f -exec ls -lhS {} + 2>/dev/null | sort -k5 -h -r | head -"$count"; }
function disk-dirs()    { dust -d 1 -n "${2:-10}" "${1:-.}"; }
function disk-total()   { dust -s -d 0 "${1:-.}"; }

log_debug "dust configured"
