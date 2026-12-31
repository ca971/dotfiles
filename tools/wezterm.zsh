#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/wezterm.zsh
# @description WezTerm integration and configuration helpers.
# @author      ca971
# @license     MIT
# @since       2025-07-17
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_WEZTERM_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_WEZTERM_LOADED=1

(( $+commands[wezterm] )) || return 0

log_debug "Configuring wezterm"

# ═══════════════════════════════════════════════════════════════════════════
# CONSTANTS
# ═══════════════════════════════════════════════════════════════════════════

readonly WEZTERM_CONFIG_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/wezterm"
readonly WEZTERM_SOURCE_DIR="${DOTFILES_DIR:-${HOME}/dev/src/github.com/ca971/dotfiles}/home/dot_config/wezterm"

# WezTerm's tree is owned by chezmoi (see docs/TERMINALS.md). There is
# deliberately no auto-clone/pull helper here: the former wezterm-enterprise
# repository must not replace the managed configuration.

# ═══════════════════════════════════════════════════════════════════════════
# ALIASES & FUNCTIONS
# ═══════════════════════════════════════════════════════════════════════════

if (( $+commands[wezterm] )); then
  alias wt-tab="wezterm cli spawn"
  alias wt-split-h="wezterm cli split-pane --horizontal"
  alias wt-split-v="wezterm cli split-pane --bottom"
  alias wt-panes="wezterm cli list"
fi

# @description  Display image inline (WezTerm imgcat)
function icat() {
  if (( $+commands[wezterm] )); then
    wezterm imgcat "$@"
  else
    log_warn "wezterm CLI not available"
  fi
}

# @description  Show the chezmoi-managed WezTerm configuration paths
function wezterm-info() {
  printf "\n  🔲 WezTerm Config\n"
  printf "  ─────────────────────────────────\n"
  printf "  Source:   %s\n" "$WEZTERM_SOURCE_DIR"
  printf "  Deployed: %s\n" "$WEZTERM_CONFIG_DIR"
  if [[ -f "${WEZTERM_CONFIG_DIR}/wezterm.lua" ]]; then
    printf "  Status:   ✅ deployed by chezmoi\n"
  else
    printf "  Status:   ❌ not deployed (run 'just apply')\n"
  fi
  printf "  ─────────────────────────────────\n\n"
}

# @description  Print how to apply WezTerm config updates through chezmoi
function wezterm-update() {
  log_info "WezTerm is managed by chezmoi. Run 'just apply' from ${DOTFILES_DIR:-${HOME}/dev/src/github.com/ca971/dotfiles}."
}

export COLORTERM="truecolor"

log_debug "wezterm configured"
