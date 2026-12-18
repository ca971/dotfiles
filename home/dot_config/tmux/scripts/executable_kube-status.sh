#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_kube-status.sh
# @description Cached statusline segment for the current Kubernetes context
#              and namespace.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# ==============================================================================
# kube-status.sh — statusline segment: Kubernetes context/namespace
# ==============================================================================
# Hidden when kubectl or a current context is unavailable.  Cached for 15 s.
# Contexts containing "prod"/"prd" are red; staging is amber; the rest cyan.
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/status-cache.sh"

cache_ttl=15

if cache_get kube "$cache_ttl"; then
  exit 0
fi

segment=""
if command -v kubectl >/dev/null 2>&1; then
  if context=$(kubectl config current-context 2>/dev/null) && [ -n "$context" ]; then
    namespace=$(kubectl config view --minify --output 'jsonpath={..namespace}' 2>/dev/null || true)
    [ -n "$namespace" ] || namespace="default"

    context_short=$(printf '%s' "$context" | cut -c1-24)
    namespace_short=$(printf '%s' "$namespace" | cut -c1-20)

    case "$(printf '%s' "$context" | tr '[:upper:]' '[:lower:]')" in
      *prod* | *prd*)
        color="#f7768e"
        ;;
      *staging* | *stage*)
        color="#e0af68"
        ;;
      *)
        color="#7dcfff"
        ;;
    esac

    segment="#[fg=#565f89,bg=#16161e] │ #[range=user|KUBE]#[fg=${color},bg=#16161e]󱃾 ${context_short}/${namespace_short}#[norange]"
  fi
fi

cache_put kube "$segment"
printf '%s' "$segment"
