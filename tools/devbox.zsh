#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/devbox.zsh
# @description Zsh completion integration for devbox.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/mise/conf.d/20-tools.toml, home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_DEVBOX_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_DEVBOX_LOADED=1

has "devbox" || return 0
log_debug "Configuring devbox"

local _devbox_bin
_devbox_bin="$(command -v devbox)"
_dotfiles_cached_init "${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}/devbox-completion.zsh" \
  "$_devbox_bin" "$_devbox_bin" completion zsh || true
unset _devbox_bin

log_debug "devbox configured"
