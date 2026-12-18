#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_docker-status.sh
# @description Cached statusline segment for running Docker/Colima
#              containers.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# ==============================================================================
# docker-status.sh — statusline segment: Docker/Colima running containers
# ==============================================================================
# Outputs nothing when Docker is unavailable.  The result is cached for 15 s so
# the statusline never pays for `docker ps` on every refresh.
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/status-cache.sh"

cache_ttl=15

if cache_get docker "$cache_ttl"; then
  exit 0
fi

segment=""
if command -v docker >/dev/null 2>&1 && containers=$(docker ps -q 2>/dev/null); then
  count=$(printf '%s\n' "$containers" | grep -c . || true)
  segment="#[fg=#565f89,bg=#16161e] │ #[range=user|DOCKER]#[fg=#7dcfff,bg=#16161e]󰡨 ${count}#[norange]"
fi

cache_put docker "$segment"
printf '%s' "$segment"
