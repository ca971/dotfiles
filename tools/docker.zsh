#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/docker.zsh
# @description Zsh integration for docker.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_DOCKER_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_DOCKER_LOADED=1

(( $+commands[docker] || $+commands[podman] ))|| return 0
log_debug "Configuring docker"

typeset -g CONTAINER_RUNTIME=""
(( $+commands[podman] )) && (( ! $+commands[docker] )) && { CONTAINER_RUNTIME="podman"; alias docker="podman"; } || CONTAINER_RUNTIME="docker"

typeset -ga COMPOSE_CMD=()

function _dotfiles_compose_cmd() {
  if (( ${#COMPOSE_CMD[@]} == 0 )); then
    if ${CONTAINER_RUNTIME} compose version &>/dev/null 2>&1; then
      COMPOSE_CMD=("$CONTAINER_RUNTIME" compose)
    elif (( $+commands[docker-compose] )); then
      COMPOSE_CMD=(docker-compose)
    fi
  fi
  (( ${#COMPOSE_CMD[@]} > 0 ))
}

function _dotfiles_compose() {
  _dotfiles_compose_cmd || {
    log_error "docker compose is unavailable"
    return 1
  }
  "${COMPOSE_CMD[@]}" "$@"
}


function dps()      { ${CONTAINER_RUNTIME} ps --format 'table {{.ID}}\t{{.Names}}\t{{.Status}}\t{{.Ports}}' "$@"; }
function dpsa()     { ${CONTAINER_RUNTIME} ps -a --format 'table {{.ID}}\t{{.Names}}\t{{.Status}}\t{{.Ports}}' "$@"; }
function dexec()    { local c; (( $+commands[fzf] )) && c=$(${CONTAINER_RUNTIME} ps --format '{{.Names}}' | fzf --header='Container') || { dps; printf "Name: "; read -r c; }; [[ -n "$c" ]] && ${CONTAINER_RUNTIME} exec -it "$c" "${1:-/bin/sh}"; }
function dlogs()    { local c="${1:-}"; [[ -z "$c" ]] && (( $+commands[fzf] )) && c=$(${CONTAINER_RUNTIME} ps --format '{{.Names}}' | fzf --header='Logs'); [[ -n "$c" ]] && ${CONTAINER_RUNTIME} logs -f --tail=100 "$c"; }
function dstopall() { local ids=$(${CONTAINER_RUNTIME} ps -q); [[ -n "$ids" ]] && echo "$ids" | xargs ${CONTAINER_RUNTIME} stop || log_info "No running containers"; }
function dclean()   { printf "Prune everything? [y/N]: "; read -rk1 c; echo; [[ "${c:l}" == "y" ]] && ${CONTAINER_RUNTIME} system prune -af --volumes; }
function dstats()   { ${CONTAINER_RUNTIME} stats --format 'table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}'; }
function drun()     { ${CONTAINER_RUNTIME} run --rm -it "$@"; }

function dcup()      { _dotfiles_compose up -d --build "$@"; }
function dcdown()    { _dotfiles_compose down "$@"; }
function dclogs()    { _dotfiles_compose logs -f "$@"; }
function dcrestart() { _dotfiles_compose restart "$@"; }
function dcps()      { _dotfiles_compose ps "$@"; }

function docker-info() {
  _dotfiles_compose_cmd || true
  local compose_display="${(j: :)COMPOSE_CMD}"
  [[ -n "$compose_display" ]] || compose_display="none"
  printf "\n  🐳 Docker\n  ─────────────────\n  Runtime: %s\n  Compose: %s\n  Running: %s\n  ─────────────────\n\n" "$CONTAINER_RUNTIME" "$compose_display" "$(${CONTAINER_RUNTIME} ps -q 2>/dev/null | wc -l | tr -d ' ')"
}

log_debug "docker configured"
