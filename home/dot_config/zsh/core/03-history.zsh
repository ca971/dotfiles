#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/zsh/core/03-history.zsh
# @description Configure zsh history storage, filtering, and maintenance
#              helpers. The history stays private and common secret-bearing
#              commands are not recorded.
# @author      ca971
# @license     MIT
# @since       2025-07-14
# @see         home/dot_config/zsh/dot_zshrc, tools/atuin.zsh
# ═══════════════════════════════════════════════════════════════════════════

# ═══════════════════════════════════════════════════════════════════════════
# MODULE DEFINITION
# ═══════════════════════════════════════════════════════════════════════════

# NOTE: Sourcing this module more than once (tests, re-sourced .zshrc) must not
# reset user history settings or install the hook twice.
[[ -n "${_ZSH_CORE_HISTORY_LOADED:-}" ]] && return 0
readonly _ZSH_CORE_HISTORY_LOADED=1

# ═══════════════════════════════════════════════════════════════════════════
# HISTORY CONFIGURATION
# ═══════════════════════════════════════════════════════════════════════════

# Store history under XDG state so it remains separate from the managed tree.
export HISTFILE="${ZSH_STATE_DIR}/history"

# NOTE: Atuin is the primary history search interface; the native zsh history
# remains a bounded fallback. Keep 100,000 entries instead of an impractically
# large million-entry cap.
export HISTSIZE=100000
export SAVEHIST=100000

# Ensure the parent directory exists before zsh opens the history file.
# ${HISTFILE:h} avoids a `dirname` fork on every shell.
[[ -d "${HISTFILE:h}" ]] || mkdir -p "${HISTFILE:h}" 2>/dev/null

# WARNING: History may contain credentials despite the filters below. Keep the
# file private and never synchronize it to a public repository.
if [[ ! -f "$HISTFILE" ]]; then
  touch "$HISTFILE"
  chmod 600 "$HISTFILE"
fi

# ═══════════════════════════════════════════════════════════════════════════
# HISTORY FILTERING
# ═══════════════════════════════════════════════════════════════════════════

# Routine commands omitted from history. This removes noise, not secrets;
# secret handling is best-effort and happens in the hook below.
export HISTORY_IGNORE="(ls|ll|la|cd|cd ..|pwd|exit|clear|cls|c|q|history|h)"

# @description Reject commands that should not be written to history.
# @param       $1  String  Command line zsh is about to record.
# @return      1 to discard the command, 0 to record it.
function zshaddhistory() {
  local line="${1%%$'\n'}"
  local cmd="${line%% *}"

  # Discard very short commands (likely typos).
  [[ ${#line} -lt 3 ]] && return 1

  # Discard commands whose leading space requests private history.
  [[ "$line" == " "* ]] && return 1

  # Reject common credential assignments and inline authentication patterns.
  case "$line" in
    *password*=*|*PASSWORD*=*|*secret*=*|*SECRET*=*|*token*=*|*TOKEN*=*|*api_key*=*|*API_KEY*=*|*apikey*=*|*APIKEY*=*)
      return 1
      ;;
    *auth*=*|*AUTH*=*|*credential*=*|*CREDENTIAL*=*)
      return 1
      ;;
    export\ *PASSWORD*|export\ *TOKEN*|export\ *SECRET*|export\ *KEY*)
      return 1
      ;;
    *AWS_SECRET*|*GITHUB_TOKEN*|*GH_TOKEN*|*SSH_KEY*|*PRIVATE_KEY*)
      return 1
      ;;
    *BEGIN\ *PRIVATE\ KEY*|curl\ *-H*[Aa]uth*|curl\ *-u\ *|*mysql\ *-p*|*pgpassword*|*PGPASSWORD*)
      return 1
      ;;
  esac

  # Reject job-control and session-management noise.
  case "$cmd" in
    fg|bg|jobs|disown|exit|logout|clear|reset|cls|c|q)
      return 1
      ;;
  esac

  return 0
}

# ═══════════════════════════════════════════════════════════════════════════
# HISTORY UTILITIES
# ═══════════════════════════════════════════════════════════════════════════

# @description Search the in-memory history for a grep-compatible pattern.
# @param       $1  String  Search pattern.
# @return      0 on success; 1 when the pattern is missing.
function hsearch() {
  if [[ -z "$1" ]]; then
    print -u2 -r -- "Usage: hsearch <pattern>"
    return 1
  fi
  fc -ln 0 | grep --color=auto -i "$1"
}

# @description Print the most frequently used commands from memory.
# @param       $1  Integer  Number of commands to show (default: 20).
# @return      0; writes a ranked report to stdout.
function htop() {
  local count="${1:-20}"
  fc -ln 0 | \
    awk '{ print $1 }' | \
    sort | \
    uniq -c | \
    sort -rn | \
    head -"${count}" | \
    awk '{printf "  %5d  %s\n", $1, $2}'
}

# @description Print statistics for the on-disk and in-memory history.
# @return      0; writes a formatted report to stdout.
function hstats() {
  local total_file total_mem filesize

  total_file=$(wc -l < "$HISTFILE" 2>/dev/null || echo "0")
  total_mem=$( (( ${#history} )) 2>/dev/null || echo "N/A" )

  if command -v stat &>/dev/null; then
    if [[ "$ZSH_PLATFORM" == "darwin" ]]; then
      filesize=$(stat -f%z "$HISTFILE" 2>/dev/null)
    else
      filesize=$(stat --printf="%s" "$HISTFILE" 2>/dev/null)
    fi
    # Render the byte count in the largest useful unit.
    if (( filesize > 1048576 )); then
      filesize="$(( filesize / 1048576 ))MB"
    elif (( filesize > 1024 )); then
      filesize="$(( filesize / 1024 ))KB"
    else
      filesize="${filesize}B"
    fi
  else
    filesize="N/A"
  fi

  printf "\n  📊 History Statistics\n"
  printf "  ─────────────────────────\n"
  printf "  File:        %s\n" "$HISTFILE"
  printf "  Size:        %s\n" "$filesize"
  printf "  Lines:       %s\n" "$total_file"
  printf "  In memory:   %s\n" "${#history}"
  printf "  HISTSIZE:    %s\n" "$HISTSIZE"
  printf "  SAVEHIST:    %s\n" "$SAVEHIST"
  printf "\n"
}

# @description Remove duplicate entries from the history file.
# @return      0 after processing; 1 when the rewrite fails. Writes a status
#              line to stdout.
function hclean() {
  if [[ ! -f "$HISTFILE" ]]; then
    return 0
  fi

  local tmpfile
  tmpfile="$(mktemp "${HISTFILE}.tmp.XXXXXX")" || {
    print -u2 -r -- "hclean: unable to create a temporary history file"
    return 1
  }

  # NOTE: The temporary file lives beside the history file and is set to 0600
  # before any data is written, so the atomic replacement stays private.
  if ! chmod 600 "$tmpfile"; then
    rm -f "$tmpfile"
    print -u2 -r -- "hclean: unable to secure the temporary history file"
    return 1
  fi

  # Preserve the extended history format while removing duplicates.
  if ! awk '!seen[$0]++' "$HISTFILE" > "$tmpfile"; then
    rm -f "$tmpfile"
    print -u2 -r -- "hclean: unable to rewrite the history file"
    return 1
  fi

  if ! mv -f "$tmpfile" "$HISTFILE"; then
    rm -f "$tmpfile"
    print -u2 -r -- "hclean: unable to replace the history file"
    return 1
  fi

  print -r -- "History cleaned: duplicates removed"
  # Reload the in-memory history from the rewritten file.
  fc -R
}

# @description Back up the history file with a timestamped name.
# @return      0 after processing; writes a status line to stdout.
function hbackup() {
  [[ -f "$HISTFILE" ]] || return 0
  local backup
  backup="$(mktemp "${HISTFILE}.backup.$(date +%Y%m%d_%H%M%S).XXXXXX")" || {
    print -u2 -r -- "hbackup: unable to create a temporary history backup"
    return 1
  }
  chmod 600 "$backup"
  if ! cp -- "$HISTFILE" "$backup"; then
    rm -f -- "$backup"
    print -u2 -r -- "hbackup: unable to copy the history file"
    return 1
  fi
  print -r -- "History backed up to: $backup"
}
