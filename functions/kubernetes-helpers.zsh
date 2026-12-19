#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        functions/kubernetes-helpers.zsh
# @description Advanced Kubernetes workflow functions. Extends
#              tools/kubernetes.zsh with debugging, resource management,
#              secret handling, and cluster analysis utilities.
# @author      ca971
# @license     MIT
# @since       2025-07-14
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

# ── Guard ────────────────────────────────────────────────────────────────────
[[ -n "${_ZSH_FUNCTIONS_K8S_HELPERS_LOADED:-}" ]] && return 0
readonly _ZSH_FUNCTIONS_K8S_HELPERS_LOADED=1

has "kubectl" || return 0

# ═══════════════════════════════════════════════════════════════════════════
# DEBUGGING
# ═══════════════════════════════════════════════════════════════════════════

# @description  Show events for a specific pod (sorted by time)
# @param  $1    string  Pod name (partial match)
# @return       void
function k-events() {
  local pod="${1:-}"
  if [[ -n "$pod" ]]; then
    kubectl get events --sort-by='.lastTimestamp' --field-selector "involvedObject.name=${pod}" 2>/dev/null || \
      kubectl get events --sort-by='.lastTimestamp' | grep -i "$pod"
  else
    kubectl get events --sort-by='.lastTimestamp' | tail -30
  fi
}

# @description  Debug a pod by running a temporary debugging container
# @param  $1    string  Pod name
# @param  $2    string  (optional) Debug image (default: busybox)
# @return       void
function k-debug() {
  local pod="${1:?Usage: k-debug <pod> [image]}"
  local image="${2:-busybox}"
  kubectl debug -it "$pod" --image="$image" --target="$pod"
}

# @description  Show resource requests and limits for pods
# @return       void
function k-resources() {
  kubectl get pods -o custom-columns=\
'NAME:.metadata.name,'\
'CPU_REQ:.spec.containers[*].resources.requests.cpu,'\
'CPU_LIM:.spec.containers[*].resources.limits.cpu,'\
'MEM_REQ:.spec.containers[*].resources.requests.memory,'\
'MEM_LIM:.spec.containers[*].resources.limits.memory,'\
'STATUS:.status.phase' "$@"
}

# ═══════════════════════════════════════════════════════════════════════════
# SECRET MANAGEMENT
# ═══════════════════════════════════════════════════════════════════════════

# @description  Decode and display a Kubernetes secret
# @param  $1    string  Secret name
# @return       void
function k-secret-decode() {
  local secret_name="${1:-}"

  if [[ -z "$secret_name" ]] && has "fzf"; then
    secret_name=$(kubectl get secrets --no-headers -o custom-columns=':metadata.name' | \
      fzf --header='🔐 Select secret to decode')
  fi

  [[ -z "$secret_name" ]] && return 1

  printf "\n  🔐 Secret: %s\n\n" "$secret_name"
  kubectl get secret "$secret_name" -o json 2>/dev/null | \
    python3 -c "
import json, base64, sys
data = json.load(sys.stdin).get('data', {})
for k, v in sorted(data.items()):
    decoded = base64.b64decode(v).decode('utf-8', errors='replace')
    print(f'  {k} = {decoded}')
" 2>/dev/null || log_error "Failed to decode secret: %s" "$secret_name"
}

# @description  Create or update a generic secret; values are read from hidden stdin prompts
# @param  $1    string  Secret name
# @param  $@    string  Key names (values are never accepted as arguments)
# @return       void
function k-secret-create() {
  local name="${1:-}"
  if [[ -z "$name" ]] || (( $# < 2 )); then
    log_error "Usage: k-secret-create <name> <key> [key ...]"
    log_error "Values are prompted for; do not pass them as arguments."
    return 1
  fi
  shift

  local key
  for key in "$@"; do
    if [[ "$key" == *=* ]]; then
      log_error "Secret values must not be passed as arguments."
      log_error "Usage: k-secret-create <name> <key> [key ...] (values are prompted)"
      return 1
    fi
    if [[ ! "$key" =~ '^[A-Za-z0-9._-]+$' ]]; then
      log_error "Invalid secret key: %s" "$key"
      return 1
    fi
  done

  if [[ ! "$name" =~ '^[a-z0-9]([-a-z0-9]*[a-z0-9])?(\.[a-z0-9]([-a-z0-9]*[a-z0-9])?)*$' ]]; then
    log_error "Invalid secret name: %s" "$name"
    return 1
  fi

  setopt localoptions pipefail

  local manifest
  manifest=$(mktemp "${TMPDIR:-/tmp}/dotfiles-k8s-secret.XXXXXX") || {
    log_error "Could not create private temporary manifest"
    return 1
  }
  chmod 600 "$manifest" 2>/dev/null

  {
    {
      printf 'apiVersion: v1\n'
      printf 'kind: Secret\n'
      printf 'metadata:\n  name: %s\n' "$name"
      printf 'type: Opaque\n'
      printf 'data:\n'

      local value encoded read_status
      for key in "$@"; do
        printf '  %s: ' "$key" >&2
        IFS= read -rs value
        read_status=$?
        printf '\n' >&2
        if (( read_status != 0 )); then
          log_error "No value provided for %s" "$key"
          return 1
        fi

        encoded=$(printf '%s' "$value" | base64 | tr -d '\n') || {
          log_error "Could not encode value for %s" "$key"
          return 1
        }
        printf '  %s: %s\n' "$key" "$encoded"
      done
    } > "$manifest"

    chmod 600 "$manifest" 2>/dev/null
    kubectl apply -f - < "$manifest" || {
      log_error "Failed to create secret: %s" "$name"
      return 1
    }
    log_info "Secret created: %s" "$name"
  } always {
    rm -f -- "$manifest"
  }
}

# ═══════════════════════════════════════════════════════════════════════════
# RESOURCE MANAGEMENT
# ═══════════════════════════════════════════════════════════════════════════

# @description  Show all pods in CrashLoopBackOff or Error state
# @return       void
function k-failing() {
  printf "\n  ⚠️  Failing Pods\n\n"
  kubectl get pods --all-namespaces --field-selector 'status.phase!=Running,status.phase!=Succeeded' \
    -o custom-columns='NAMESPACE:.metadata.namespace,NAME:.metadata.name,STATUS:.status.phase,RESTARTS:.status.containerStatuses[*].restartCount' 2>/dev/null
}

# @description  Restart a deployment (rolling restart)
# @param  $1    string  Deployment name
# @return       void
function k-restart() {
  local deploy="${1:-}"

  if [[ -z "$deploy" ]] && has "fzf"; then
    deploy=$(kubectl get deploy --no-headers -o custom-columns=':metadata.name' | \
      fzf --header='🔄 Select deployment to restart')
  fi

  if [[ -n "$deploy" ]]; then
    kubectl rollout restart deployment "$deploy"
    log_info "Rolling restart: %s" "$deploy"
    kubectl rollout status deployment "$deploy"
  fi
}

# @description  Scale a deployment interactively
# @param  $1    string   Deployment name
# @param  $2    integer  Replica count
# @return       void
function k-scale() {
  local deploy="${1:-}"
  local replicas="${2:-}"

  if [[ -z "$deploy" ]] && has "fzf"; then
    deploy=$(kubectl get deploy --no-headers -o custom-columns=':metadata.name,:spec.replicas' | \
      fzf --header='📈 Select deployment to scale' | awk '{print $1}')
  fi

  if [[ -z "$replicas" ]]; then
    printf "Replicas: "
    read -r replicas
  fi

  if [[ -n "$deploy" ]] && [[ -n "$replicas" ]]; then
    kubectl scale deployment "$deploy" --replicas="$replicas"
    log_info "Scaled %s to %s replicas" "$deploy" "$replicas"
  fi
}

# @description  Show a quick cluster health summary
# @return       void
function k-health() {
  printf "\n  ☸ Cluster Health\n"
  printf "  ───────────────────────────────────\n"

  local nodes_total nodes_ready
  nodes_total=$(kubectl get nodes --no-headers 2>/dev/null | wc -l | tr -d ' ')
  nodes_ready=$(kubectl get nodes --no-headers 2>/dev/null | grep -c " Ready")
  printf "  Nodes:       %s/%s ready\n" "$nodes_ready" "$nodes_total"

  local pods_running pods_total
  pods_total=$(kubectl get pods --all-namespaces --no-headers 2>/dev/null | wc -l | tr -d ' ')
  pods_running=$(kubectl get pods --all-namespaces --no-headers --field-selector 'status.phase=Running' 2>/dev/null | wc -l | tr -d ' ')
  printf "  Pods:        %s/%s running\n" "$pods_running" "$pods_total"

  local failing
  failing=$(kubectl get pods --all-namespaces --no-headers 2>/dev/null | grep -cE 'CrashLoopBackOff|Error|ImagePullBackOff')
  printf "  Failing:     %s\n" "$failing"

  printf "  ───────────────────────────────────\n\n"
}

log_debug "Kubernetes helper functions loaded"
