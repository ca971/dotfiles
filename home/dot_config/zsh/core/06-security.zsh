#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/zsh/core/06-security.zsh
# @description Security hardening for the ZSH shell environment. Implements
#              protections against common attack vectors: path injection,
#              credential leaks, unsafe permissions, and command injection.
# @author      ca971
# @license     MIT
# @since       2025-07-14
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

# ── Guard: prevent double-sourcing ───────────────────────────────────────────
[[ -n "${_ZSH_CORE_SECURITY_LOADED:-}" ]] && return 0
readonly _ZSH_CORE_SECURITY_LOADED=1


# ═══════════════════════════════════════════════════════════════════════════
# PATH SECURITY
# ═══════════════════════════════════════════════════════════════════════════

# Remove current-directory, empty, relative, missing and (as root) unsafe
# entries. The helper lives in path.zsh so later PATH rebuilds cannot undo it.
if (( $+functions[_dotfiles_path_clean] )); then
  _dotfiles_path_clean
else
  path=("${(@)path:#.}")
  path=("${(@)path:#}")
fi

# ═══════════════════════════════════════════════════════════════════════════
# FILE PERMISSION DEFAULTS
# ═══════════════════════════════════════════════════════════════════════════

# @description Set umask to prevent group/other write access on new files
#   022 → owner: rwx, group: r-x, others: r-x
#   077 → owner: rwx, group: ---, others: --- (more restrictive)
if (( ZSH_IS_ROOT )); then
  umask 077  # Restrictive for root
else
  umask 022  # Standard for regular users
fi

# ═══════════════════════════════════════════════════════════════════════════
# PRIVATE DIRECTORY PERMISSIONS — RUN IN BACKGROUND
# ═══════════════════════════════════════════════════════════════════════════

function _secure_ssh_permissions() {
  local ssh_dir="${HOME}/.ssh"
  [[ -d "$ssh_dir" ]] || return 0

  chmod 700 "$ssh_dir" 2>/dev/null

  # -- Batch chmod instead of per-file loop
  find "$ssh_dir" -maxdepth 1 -type f -name "id_*" ! -name "*.pub" -exec chmod 600 {} + 2>/dev/null
  find "$ssh_dir" -maxdepth 1 -type f -name "*.pub" -exec chmod 644 {} + 2>/dev/null
  [[ -f "${ssh_dir}/config" ]] && chmod 600 "${ssh_dir}/config" 2>/dev/null
  [[ -f "${ssh_dir}/authorized_keys" ]] && chmod 600 "${ssh_dir}/authorized_keys" 2>/dev/null
  [[ -f "${ssh_dir}/known_hosts" ]] && chmod 644 "${ssh_dir}/known_hosts" 2>/dev/null
}

# -- Run in background to not block startup
function _secure_gpg_permissions() {
  local gpg_dir="${GNUPGHOME:-${XDG_DATA_HOME:-${HOME}/.local/share}/gnupg}"
  [[ -d "$gpg_dir" ]] || return 0

  chmod 700 "$gpg_dir" 2>/dev/null
  find "$gpg_dir" -type f -exec chmod 600 {} + 2>/dev/null
  find "$gpg_dir" -type d -exec chmod 700 {} + 2>/dev/null
}

function _secure_private_permissions() {
  _secure_ssh_permissions
  _secure_gpg_permissions
}

# -- Run the repairs in one disowned process at most once a day. Running the
#    sweep on every interactive shell scales with the keyring; the stamp keeps
#    the protection without the per-shell cost.
_sweep_stamp="${ZSH_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/zsh}/private-permissions.stamp"
_sweep_due=1
if zstat -A _sweep_stat +mtime -- "$_sweep_stamp" 2>/dev/null; then
  (( EPOCHSECONDS - _sweep_stat[1] < 86400 )) && _sweep_due=0
fi
if (( _sweep_due )); then
  print -r -- "${EPOCHSECONDS:-0}" >| "$_sweep_stamp" 2>/dev/null
  _secure_private_permissions &!
fi
unset _sweep_stamp _sweep_due _sweep_stat

# ═══════════════════════════════════════════════════════════════════════════
# HISTORY FILE PERMISSIONS
# ═══════════════════════════════════════════════════════════════════════════

# @description Ensure history file is not readable by others. Skip the fork
# when the mode is already 0600 (the common case).
if [[ -f "${HISTFILE:-}" ]]; then
  zstat -A _hist_stat +mode -- "$HISTFILE" 2>/dev/null
  if (( ( ${_hist_stat[1]:-0} & 8#077 ) != 0 )); then
    chmod 600 "$HISTFILE" 2>/dev/null
  fi
  unset _hist_stat
fi

# ═══════════════════════════════════════════════════════════════════════════
# CREDENTIAL LEAK PREVENTION
# ═══════════════════════════════════════════════════════════════════════════

# @description Safe 'env' command that masks sensitive values
function senv() {
  env | sed -E \
    's/(.*[Tt]oken.*=|.*[Ss]ecret.*=|.*[Pp]assword.*=|.*[Kk]ey.*=|.*[Aa]uth.*=)(.*)/\1*****/g' | \
    sort
}

# @description Redact a specific environment variable value in display
# @param  $1  string  Variable name to display (redacted)
# @return void (prints to stdout)
function redact() {
  local var_name="$1"
  local var_value="${(P)var_name}"
  if [[ -n "$var_value" ]]; then
    local shown="${var_value:0:4}"
    printf "%s=%s...[REDACTED]\n" "$var_name" "$shown"
  else
    printf "%s=(not set)\n" "$var_name"
  fi
}

# ═══════════════════════════════════════════════════════════════════════════
# SECURE TEMPORARY FILES
# ═══════════════════════════════════════════════════════════════════════════

# @description Create a secure temporary directory for the session. Prefer the
#              zsh/files builtin mkdir (no fork); fall back to mktemp -d.
ZSH_SECURE_TMPDIR=""
if zmodload -F zsh/files b:zf_mkdir 2>/dev/null; then
  for _secure_try in 1 2 3; do
    printf -v _secure_suffix '%08x' $(( (RANDOM << 16) | RANDOM ))
    _secure_candidate="${TMPDIR:-/tmp}/zsh-secure-${USER}.${_secure_suffix}"
    if zf_mkdir -m 700 "$_secure_candidate" 2>/dev/null; then
      ZSH_SECURE_TMPDIR="$_secure_candidate"
      break
    fi
  done
fi
[[ -n "$ZSH_SECURE_TMPDIR" ]] ||
  ZSH_SECURE_TMPDIR="$(command mktemp -d "${TMPDIR:-/tmp}/zsh-secure-${USER}.XXXXXXXX" 2>/dev/null)"
unset _secure_try _secure_suffix _secure_candidate
export ZSH_SECURE_TMPDIR

# @description Create a secure temporary file
# @param  $1    string  (optional) Prefix for the temporary file
# @return       Prints the path to the created temporary file
function secure_tmpfile() {
  local prefix="${1:-zsh}"
  local tmpfile
  [[ -n "${ZSH_SECURE_TMPDIR:-}" && -d "$ZSH_SECURE_TMPDIR" ]] || return 1
  tmpfile=$(mktemp "${ZSH_SECURE_TMPDIR}/${prefix}.XXXXXXXX") || return 1
  chmod 600 "$tmpfile"
  printf '%s\n' "$tmpfile"
}

# @description Cleanup secure tmpdir on shell exit
function _cleanup_secure_tmpdir() {
  [[ -n "${ZSH_SECURE_TMPDIR:-}" && -d "$ZSH_SECURE_TMPDIR" ]] &&
    rm -rf -- "$ZSH_SECURE_TMPDIR" >/dev/null 2>&1
}
# -- Register cleanup trap (only for interactive shells)
if [[ -o interactive ]]; then
  trap '_cleanup_secure_tmpdir' EXIT
fi

# ═══════════════════════════════════════════════════════════════════════════
# PASTE PROTECTION — BRACKETED PASTE MODE
# ═══════════════════════════════════════════════════════════════════════════

# @description Enable bracketed paste mode to prevent automatic execution
#              of pasted text containing newlines (paste bomb protection)
autoload -Uz bracketed-paste-magic
zle -N bracketed-paste bracketed-paste-magic

# @description Enable URL quoting for safe pasting of URLs
autoload -Uz url-quote-magic
zle -N self-insert url-quote-magic

# ═══════════════════════════════════════════════════════════════════════════
# RESTRICTED SHELL DETECTION
# ═══════════════════════════════════════════════════════════════════════════

# @description Warn if running in a restricted shell mode
if [[ -o restricted ]]; then
  print -u2 -r -- "Running in restricted shell mode — some features may be limited"
fi
