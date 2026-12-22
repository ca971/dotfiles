#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/zoxide.zsh
# @description Zoxide integration with smart directory jumping and
#              interactive pickers.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         https://github.com/ajeetdsouza/zoxide
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_ZOXIDE_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_ZOXIDE_LOADED=1

has "zoxide" || return 0
log_debug "Configuring zoxide"

# ── Optional tuning ──────────────────────────────────────────────────────────
# Extra flags appended to the Zoxide fzf options (after the defaults below).
# Set in local/local.zsh, for example:
#
#   ZOXIDE_FZF_OPTS+=' --bind=ctrl-y:accept'
#
# Useful Zoxide variables (leave unset for defaults):
#   _ZO_EXCLUDE_DIRS      Glob list of directories never to add
#   _ZO_MAXAGE            Maximum total age of the database
#   _ZO_ECHO=1            Print the matched directory when jumping
#   _ZO_RESOLVE_SYMLINKS=1  Store resolved paths
#   _ZO_DATA_DIR          Database directory (default: XDG data dir)

# ── Initialize Zoxide ────────────────────────────────────────────────────────
# `--cmd z` is what defines the `z` command and registers its completion.
# The generated init also defines `zi`; zinit already owns that alias, so keep
# it and expose the Zoxide picker as `zz` (defined below).
typeset -g _zoxide_previous_zi=""
if (( $+aliases[zi] )); then
  _zoxide_previous_zi="${aliases[zi]}"
fi

local _zoxide_bin
_zoxide_bin="$(command -v zoxide 2>/dev/null)"
_dotfiles_cached_init "${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}/zoxide-init-z.zsh" \
  "$_zoxide_bin" "$_zoxide_bin" init zsh --cmd z || true
unset _zoxide_bin

if [[ -n "$_zoxide_previous_zi" ]]; then
  unfunction zi 2>/dev/null
  alias zi="$_zoxide_previous_zi"
fi
unset _zoxide_previous_zi

# Preserve the smart-cd ergonomics from the previous `--cmd cd` setup.
# `cd foo` still falls back to Zoxide when `foo` is not a local directory.
function cd()  { __zoxide_z "$@" }
function cdi() { __zoxide_zi "$@" }
function zz()  { __zoxide_zi "$@" }

# ── Completion: local directories + Zoxide history ───────────────────────────
# Zoxide's generated completer lists local directories on the first Tab and
# opens its frecency picker on Space-Tab. Keep that picker, but merge local
# children with saved paths for the first argument so one Tab exposes both.
# Cap saved entries so the native zsh menu stays below LISTMAX; override with
# ZOXIDE_COMPLETION_LIMIT. Reuse `_cd`'s group description for one group.
function __dotfiles_z_complete() {
  if (( CURRENT != 2 )); then
    __zoxide_z_complete
    return
  fi

  _cd -/
  local -a _zoxide_dirs _zoxide_lines
  local -i _zoxide_limit=${ZOXIDE_COMPLETION_LIMIT:-25}
  (( _zoxide_limit > 0 )) || _zoxide_limit=25
  _zoxide_lines=("${(@f)$(command zoxide query --list --exclude "$PWD" -- "$PREFIX" 2>/dev/null | command head -n "$_zoxide_limit")}")
  local _zoxide_line
  for _zoxide_line in "${_zoxide_lines[@]}"; do
    [[ -n "$_zoxide_line" ]] && _zoxide_dirs+=("$_zoxide_line")
  done
  (( ${#_zoxide_dirs} )) || return 0

  compadd -U -J local-directories -X 'local directory' -a _zoxide_dirs
}

if (( $+functions[compdef] )); then
  compdef __dotfiles_z_complete z
fi

# ── fzf: theme-aware options and directory preview ──────────────────────────
# Zoxide launches fzf with FZF_DEFAULT_OPTS set to _ZO_FZF_OPTS. The FZF theme
# is applied later in .zshrc (themes/fzf-theme.zsh), so _ZO_FZF_OPTS is rebuilt
# on every prompt instead of being frozen during tool loading.
if (( $+commands[eza] )); then
  typeset -g _zoxide_fzf_preview="eza --icons --group-directories-first --tree --level=1 --color=always {2..} 2>/dev/null || ls -la {2..}"
else
  typeset -g _zoxide_fzf_preview="ls -la {2..}"
fi

function __zoxide_refresh() {
  # Re-assert the combined completer if a later completion reset
  # (zinit/zicompinit) restores Zoxide's local-directories-only function.
  if (( $+functions[__dotfiles_z_complete] )) && (( $+functions[compdef] )) \
    && (( $+_comps )) && [[ "${_comps[z]:-}" != "__dotfiles_z_complete" ]]; then
    compdef __dotfiles_z_complete z
  fi

  # The previous configuration used `--cmd cd` and registered Zoxide's
  # completion for `cd`. `cd` now uses native directory completion while `z`
  # owns the Zoxide completion; clear that stale compdump entry (which may be
  # replayed by a later compinit).
  if (( $+functions[_cd] )) && [[ "${_comps[cd]:-}" == "__zoxide_z_complete" ]]; then
    compdef _cd cd
  fi

  _ZO_FZF_OPTS="${FZF_DEFAULT_OPTS:-} \
    --no-sort --keep-right \
    --preview='${_zoxide_fzf_preview}' \
    --preview-window='right:45%:border-left:wrap' \
    --border-label='  zoxide  ' --prompt='  zoxide ❯  ' \
    --header='  type to filter  ·  Ctrl-/: preview  ·  Enter: jump  ·  Esc: cancel' \
    --bind='ctrl-/:toggle-preview' \
    ${ZOXIDE_FZF_OPTS:-}"
  export _ZO_FZF_OPTS
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd __zoxide_refresh
__zoxide_refresh

# ── Helpers ──────────────────────────────────────────────────────────────────

# ztop [n] — ranked directories with their Zoxide scores.
function ztop() {
  local limit="${1:-20}"
  command zoxide query --list --score 2>/dev/null | head -n "$limit" | \
    while read -r score dir; do
      [[ -n "$score" && -n "$dir" ]] || continue
      printf '  %8.1f  %s\n' "$score" "$dir"
    done
}

# zclean [-n|--dry-run] — remove database entries for directories that no
# longer exist. Without -n, the entries are removed for real.
function zclean() {
  local dry_run=0 before=0 removed=0 after=0
  local data_dir db_file dir
  local -a paths

  [[ "${1:-}" == "-n" || "${1:-}" == "--dry-run" ]] && dry_run=1

  # `zoxide query --list` hides entries whose directories are gone, so the
  # text database (zoxide 0.11's db.txt) is the source of truth for this cleanup.
  data_dir="${_ZO_DATA_DIR:-${XDG_DATA_HOME:-${HOME}/.local/share}/zoxide}"
  db_file="${data_dir}/db.txt"
  if [[ ! -r "$db_file" ]]; then
    log_error "zclean: cannot read %s" "$db_file"
    return 1
  fi

  paths=("${(@f)$(cut -f3- "$db_file" 2>/dev/null)}")
  before=${#paths}

  for dir in "${paths[@]}"; do
    [[ -n "$dir" && ! -d "$dir" ]] || continue
    (( removed++ ))
    if (( dry_run )); then
      printf '  would remove  %s\n' "$dir"
    else
      command zoxide remove -- "$dir" &>/dev/null
    fi
  done

  if (( dry_run )); then
    log_info "Stale entries: %d (database: %d)" "$removed" "$before"
  else
    after=$(wc -l < "$db_file" | tr -d ' ')
    log_info "Cleanup: %d → %d entries (%d stale removed)" "$before" "$after" "$removed"
  fi
}

# zmark [dir] — manually add a directory to the database.
function zmark() {
  local target="${1:-$PWD}"
  if [[ ! -d "$target" ]]; then
    log_error "Not a directory: %s" "$target"
    return 1
  fi
  target="${target:A}"
  command zoxide add -- "$target" >/dev/null
  log_info "Marked: %s" "$target"
}

# zedit — interactive Zoxide database editor (add/remove/re-rank entries).
function zedit() {
  command zoxide edit "$@"
}

log_debug "zoxide configured"
