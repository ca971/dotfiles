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

(( $+commands[atuin] )) || return 0
log_debug "Configuring atuin"

# ── Session bootstrap ────────────────────────────────────────────────────────
# Atuin's generated init runs `atuin uuid` when SHLVL changes. Both that call
# and `uuidgen` are subprocess forks; build a v4-shaped id with zsh builtins
# instead, then set the variables the generated init checks so it skips its
# own lookup.
if [[ -z "${ATUIN_SESSION:-}" || "${ATUIN_SHLVL:-}" != "${SHLVL:-}" ]]; then
  local _atuin_uuid
  printf -v _atuin_uuid '%04x%04x-%04x-4%03x-%04x-%04x%04x%04x' \
    $RANDOM $RANDOM $RANDOM $(( RANDOM & 0x0fff )) \
    $(( (RANDOM & 0x3fff) | 0x8000 )) $RANDOM $RANDOM $RANDOM
  export ATUIN_SESSION="${_atuin_uuid:l}"
  export ATUIN_SHLVL="${SHLVL:-}"
  unset _atuin_uuid
fi

# ── Initialize ───────────────────────────────────────────────────────────────
local _atuin_bin
_atuin_bin="${commands[atuin]}"
typeset -g _DOTFILES_ATUIN_BIN="$_atuin_bin"
unset _atuin_bin

function _dotfiles_init_atuin() {
  _dotfiles_cached_init "${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}/atuin-init.zsh" \
    "$_DOTFILES_ATUIN_BIN" atuin init zsh --disable-up-arrow || true

  # Fallback: keep the ZLE widget if the generated init did not register it.
  if (( ! ${+widgets[atuin-search]} )) && (( ${+functions[_atuin_search]} )); then
    zle -N atuin-search _atuin_search
  fi
}

if (( $+functions[zinit] )) && [[ -o interactive ]]; then
  # zinit's first turbo-loaded plugin runs this after the first prompt.
  :
else
  _dotfiles_init_atuin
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
