#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/zsh/core/07-performance.zsh
# @description Essential performance modules and prompt hooks. Larger helper
#              functions live in functions/performance.zsh and load on demand.
# @author      ca971
# @license     MIT
# @since       2025-07-14
# @see         home/dot_config/zsh/dot_zshrc, functions/performance.zsh
# ═══════════════════════════════════════════════════════════════════════════

# ── Guard: prevent double-sourcing ───────────────────────────────────────────
[[ -n "${_ZSH_CORE_PERFORMANCE_LOADED:-}" ]] && return 0
readonly _ZSH_CORE_PERFORMANCE_LOADED=1

log_debug "Configuring performance optimizations"

# ═══════════════════════════════════════════════════════════════════════════
# ZSH MODULE LOADING — LOAD ONLY ESSENTIAL MODULES
# ═══════════════════════════════════════════════════════════════════════════

# @description Load zsh/datetime for EPOCHREALTIME (high-precision timestamps)
zmodload -F zsh/datetime p:EPOCHREALTIME 2>/dev/null

# @description Load zsh/stat for builtin stat command (avoids fork)
zmodload -F zsh/stat b:zstat 2>/dev/null

# @description Load zsh/system for system-level operations
zmodload -i zsh/system 2>/dev/null

# @description Load zsh/parameter for special parameter access
zmodload -i zsh/parameter 2>/dev/null

# @description Load zsh/complist for completion listing enhancements
zmodload -i zsh/complist 2>/dev/null

# ═══════════════════════════════════════════════════════════════════════════
# PROCESS SUBSTITUTION OPTIMIZATION
# ═══════════════════════════════════════════════════════════════════════════

# @description Increase the limit on the number of open file descriptors
#              for heavy I/O operations (compilation, multiple sources)
ulimit -n 4096 2>/dev/null || true

# ═══════════════════════════════════════════════════════════════════════════
# HASH TABLE OPTIMIZATION
# ═══════════════════════════════════════════════════════════════════════════

# @description Rehash commands automatically when new executables are installed.
#              This uses TRAPUSR1 to refresh the hash table on signal.
TRAPUSR1() { rehash }

# @description Periodically check for PATH changes and rehash
#              (every 60 seconds in interactive shells)
typeset -g _ZSH_LAST_REHASH="${EPOCHREALTIME:-0}"

function _periodic_rehash() {
  local now="${EPOCHREALTIME:-$(date +%s)}"
  if (( now - _ZSH_LAST_REHASH > 60 )); then
    rehash
    _ZSH_LAST_REHASH="$now"
  fi
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd _periodic_rehash

log_debug "Performance optimizations configured"
