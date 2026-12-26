#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_startup-restore-run.sh
# @description One-shot startup hook that restores saved tmux sessions.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# Invoked by the one-shot session-created hook installed at the top of tmux.conf.
# The hook removes itself before calling this script. Ignore config reloads via
# @startup-restore-state, wait for tpm-rs to expose resurrect's restore script
# and for the initial client to attach, then run the restore with that client
# present. With no saved session, fall back to a fresh `main` session with the
# initial single pane.

set -u

state=$(tmux show-options -gqv @startup-restore-state 2>/dev/null || true)
case "$state" in
  restoring | done) exit 0 ;;
esac

tmux set-option -gq @startup-restore-state restoring 2>/dev/null || true

restore=""
i=0
while [ "$i" -lt 100 ]; do
  restore=$(tmux show-options -gqv @resurrect-restore-script-path 2>/dev/null || true)
  clients=$(tmux list-clients 2>/dev/null || true)
  [ -n "$restore" ] && [ -n "$clients" ] && break
  sleep 0.1
  i=$((i + 1))
done

# Give the client a moment to finish attaching before switching it.
sleep 0.2

# Remember the directory the client was launched from: after a restore the
# client must come back to a session there (the launching shell is the
# server's default-shell).
initial_cwd=""
initial_session=$(tmux list-clients -F '#{client_session}' 2>/dev/null | head -n 1)
if [ -n "$initial_session" ]; then
  initial_cwd=$(tmux list-panes -t "$initial_session" -F '#{pane_current_path}' 2>/dev/null | head -n 1)
fi

save_dir=$(tmux show-options -gqv @resurrect-dir 2>/dev/null || true)
if [ -z "$save_dir" ]; then
  if [ -d "$HOME/.tmux/resurrect" ]; then
    save_dir="$HOME/.tmux/resurrect"
  else
    save_dir="${XDG_DATA_HOME:-$HOME/.local/share}/tmux/resurrect"
  fi
fi

# Match the plugin's handling of ~ and $HOME in @resurrect-dir.
case "$save_dir" in
  '~'*) save_dir="$HOME${save_dir#\~}" ;;
  '$HOME'*) save_dir="$HOME${save_dir#\$HOME}" ;;
esac

if [ -f "$save_dir/last" ]; then
  if [ -n "$restore" ] && [ -x "$restore" ]; then
    "$restore"
  fi

  # The restore switched the client to a saved session. Switch it back to a
  # session for the directory it was launched from: reuse a restored session
  # already at that directory, otherwise create one named after it.
  if [ -n "$initial_cwd" ] && [ -d "$initial_cwd" ]; then
    target=$(tmux list-panes -a -F '#{session_name}|#{pane_current_path}' 2>/dev/null |
      awk -F '|' -v p="$initial_cwd" '$2 == p { print $1; exit }')
    if [ -n "$target" ]; then
      tmux switch-client -t "$target" 2>/dev/null || true
    else
      base=$(basename "$initial_cwd" | tr '.:' '__')
      [ "$initial_cwd" = "$HOME" ] && base=home
      name=$base
      n=1
      while tmux has-session -t "=$name" 2>/dev/null; do
        n=$((n + 1))
        name="$base-$n"
      done
      if tmux new-session -d -s "$name" -c "$initial_cwd" 2>/dev/null; then
        tmux switch-client -t "=$name" 2>/dev/null || true
      fi
    fi
  fi
else
  current=$(tmux list-clients -F '#{client_session}' 2>/dev/null | head -n 1)
  [ -n "$current" ] || current=$(tmux list-sessions -F '#{session_name}' 2>/dev/null | head -n 1)
  if [ -n "$current" ] && [ "$current" != "main" ]; then
    case "$current" in
      *[!0-9]*) ;;
      *)
        session_count=$(tmux list-sessions -F '#{session_name}' 2>/dev/null | wc -l | tr -d ' ')
        if [ "$session_count" -eq 1 ]; then
          tmux rename-session -t "$current" main 2>/dev/null || true
        fi
        ;;
    esac
  fi
fi

tmux set-option -gq @startup-restore-state 'done' 2>/dev/null || true
