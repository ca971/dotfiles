#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/direnv.zsh
# @description Zsh integration for direnv.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_DIRENV_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_DIRENV_LOADED=1

has "direnv" || return 0
log_debug "Configuring direnv"


local _direnv_bin
_direnv_bin="$(command -v direnv 2>/dev/null)"
_dotfiles_cached_init "${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}/direnv-hook.zsh" \
  "$_direnv_bin" "$_direnv_bin" hook zsh || true
unset _direnv_bin

function direnv-init() {
  local tpl="${1:-basic}"
  [[ -f ".envrc" ]] && { log_warn ".envrc exists"; printf "Overwrite? [y/N] "; read -rk1 c; echo; [[ "${c:l}" != "y" ]] && return 0; }
  case "$tpl" in
    python) printf "layout python3\n" > .envrc ;;
    node)   printf "layout node\n" > .envrc ;;
    go)     printf "export GOBIN=\$PWD/bin\nPATH_add bin\n" > .envrc ;;
    rust)   printf "PATH_add target/debug\nPATH_add target/release\n" > .envrc ;;
    mise)   printf "use mise\n" > .envrc ;;
    *)      printf "# Project environment\n# export MY_VAR=\"value\"\n" > .envrc ;;
  esac
  direnv allow . && log_info "Created .envrc (%s)" "$tpl"
}
function direnv-edit()   { "${EDITOR:-nvim}" .envrc; direnv allow .; }
function direnv-reload() { direnv reload; log_info "Reloaded"; }

log_debug "direnv configured"
