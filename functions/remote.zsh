#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        functions/remote.zsh
# @description Remote tmux helpers. Attach to (or create) a remote tmux
#              session over SSH or Mosh and label the local pane with the
#              remote host. @repository
#              https://github.com/ca971/dotfiles.git @author ca971 @license
#              MIT
# @author      ca971
# @license     MIT
# @since       2026-12-16
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_FUNCTIONS_REMOTE_LOADED:-}" ]] && return 0
readonly _ZSH_FUNCTIONS_REMOTE_LOADED=1

# @description  Validate and connect. The session name is restricted so it can
#               be embedded in the remote tmux command without shell surprises.
# @param  $1    string   Protocol: ssh or mosh
# @param  $2    string   SSH config alias, hostname, or user@host
# @param  $3    string   Remote tmux session name
function _remote_tmux_connect() {
  local proto="$1" host="$2" session="$3"

  if [[ -z "$host" || "$host" == -* ]]; then
    print -u2 "remote: invalid host: $host"
    return 2
  fi
  if [[ ! "$session" =~ '^[A-Za-z0-9._-]+$' ]]; then
    print -u2 "remote: invalid session name: $session"
    return 2
  fi

  # Local tmux pane title when invoked from inside tmux.
  if [[ -n "${TMUX:-}" && -n "${TMUX_PANE:-}" ]]; then
    tmux select-pane -t "$TMUX_PANE" -T "$proto $host" 2>/dev/null || true
  fi

  if [[ "$proto" == "ssh" ]]; then
    command ssh -t "$host" "tmux new-session -A -s '$session'"
  else
    command mosh "$host" -- tmux new-session -A -s "$session"
  fi
}

# @description  SSH to a host and attach/create its remote tmux session
# @param  $1    string  SSH config alias, hostname, or user@host
# @param  $2    string  (optional) remote session name (default: main)
function tssh() {
  if (( $# < 1 || $# > 2 )); then
    print -u2 "usage: tssh <host> [session]"
    return 2
  fi
  _remote_tmux_connect ssh "$1" "${2:-main}"
}

# @description  Connect over Mosh and attach/create the remote tmux session
# @param  $1    string  SSH config alias, hostname, or user@host
# @param  $2    string  (optional) remote session name (default: main)
function mssh() {
  if (( $# < 1 || $# > 2 )); then
    print -u2 "usage: mssh <host> [session]"
    return 2
  fi
  _remote_tmux_connect mosh "$1" "${2:-main}"
}
