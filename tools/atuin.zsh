#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/atuin.zsh
# @description Zsh integration for atuin.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_ATUIN_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_ATUIN_LOADED=1

has "atuin" || return 0
log_debug "Configuring atuin"

# ── Session bootstrap ────────────────────────────────────────────────────────
# Atuin's generated init runs `atuin uuid` when SHLVL changes. Calling the
# mise shim for a UUID is unnecessarily expensive; use the native uuidgen when
# available and let the generated init preserve its normal fallback otherwise.
if [[ -z "${ATUIN_SESSION:-}" || "${ATUIN_SHLVL:-}" != "${SHLVL:-}" ]]; then
  if (( $+commands[uuidgen] )); then
    local _atuin_uuid
    _atuin_uuid="$(uuidgen 2>/dev/null)"
    if [[ -n "$_atuin_uuid" ]]; then
      export ATUIN_SESSION="${_atuin_uuid:l}"
      export ATUIN_SHLVL="${SHLVL:-}"
    fi
    unset _atuin_uuid
  fi
fi

# ── Initialize ───────────────────────────────────────────────────────────────
local _atuin_bin
_atuin_bin="$(command -v atuin)"
_dotfiles_cached_init "${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}/atuin-init.zsh" \
  "$_atuin_bin" atuin init zsh --disable-up-arrow || true
unset _atuin_bin

# ── Fallback: Saves the ZLE widget if the atuin init command fails ───────────
if (( ! ${+widgets[atuin-search]} )) && (( ${+functions[_atuin_search]} )); then
    zle -N atuin-search _atuin_search
fi

# ── Auto-Setup Symlink ───────────────────────────────────────────────────────
readonly ATUIN_SRC_DIR="${DOTFILES_DIR}/home/dot_config/atuin"
readonly ATUIN_DST_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/atuin"

function _atuin_auto_setup() {
    local src="${ATUIN_SRC_DIR}"
    [[ -d "$src" ]] || return 0
    if [[ -d "$ATUIN_DST_DIR" && ! -L "$ATUIN_DST_DIR" ]]; then
        mv "$ATUIN_DST_DIR" "${ATUIN_DST_DIR}.bak.$(date +%s)" 2>/dev/null
    fi
    if [[ ! -L "$ATUIN_DST_DIR" ]] || \
       [[ "$(readlink "$ATUIN_DST_DIR" 2>/dev/null)" != "$src" ]]; then
        ln -sf "$src" "$ATUIN_DST_DIR" 2>/dev/null
    fi
}
# disabled for v3 (chezmoi manages config): _atuin_auto_setup

# ── Functions ────────────────────────────────────────────────────────────────
function atuin-status() {
    local t
    t=$(atuin history list --format '{id}' 2>/dev/null | wc -l | tr -d ' ')
    printf "\n  📜 Atuin\n  ─────────────────────\n"
    printf "  Entries: %s\n  Config:  %s\n  ─────────────────────\n\n" \
        "$t" "${ATUIN_CONFIG_DIR}"
}
function asearch()      { atuin search "$@"; }
function atop()         { atuin stats; }
function atuin-import() { log_info "Importing..."; atuin import auto; }
function atuin-sync()   { log_info "Syncing..."; atuin sync; }

log_debug "atuin configured"
