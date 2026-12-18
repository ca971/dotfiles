#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_remote-status.sh
# @description Statusline segment that indicates SSH, Mosh, or local session
#              transport.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# ==============================================================================
# remote-status.sh — statusline segment: remote tmux transport badge
# ==============================================================================
# A tmux server started from an SSH or Mosh session inherits SSH_CONNECTION /
# SSH_CLIENT (SSH) or MOSH_CLIENT_PID (Mosh). Show a compact transport badge
# next to the host segment. A local tmux server prints nothing.
# ==============================================================================

set -u

if [ -n "${MOSH_CLIENT_PID:-}${MOSH_SERVER_NETWORK_TMOUT:-}${MOSH_SERVER_SIGNAL_TMOUT:-}" ]; then
  proto="MOSH"
elif [ -n "${SSH_CONNECTION:-}${SSH_CLIENT:-}${SSH_TTY:-}" ]; then
  proto="SSH"
else
  exit 0
fi

printf '#[fg=#565f89,bg=#16161e] │ #[fg=#e0af68,bg=#16161e]󰣀 %s' "$proto"
