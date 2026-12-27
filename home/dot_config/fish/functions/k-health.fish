# @file        home/dot_config/fish/functions/k-health.fish
# @description Show a quick cluster health summary.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function k-health --description 'Show a quick cluster health summary'
    printf '\n  ☸ Cluster Health\n'
    printf '  ───────────────────────────────────\n'

    set -l nodes_total (command kubectl get nodes --no-headers 2>/dev/null | command wc -l | command tr -d ' ')
    set -l nodes_ready (command kubectl get nodes --no-headers 2>/dev/null | command grep -c ' Ready')
    printf '  Nodes:       %s/%s ready\n' "$nodes_ready" "$nodes_total"

    set -l pods_total (command kubectl get pods --all-namespaces --no-headers 2>/dev/null | command wc -l | command tr -d ' ')
    set -l pods_running (command kubectl get pods --all-namespaces --no-headers --field-selector 'status.phase=Running' 2>/dev/null | command wc -l | command tr -d ' ')
    printf '  Pods:        %s/%s running\n' "$pods_running" "$pods_total"

    set -l failing (command kubectl get pods --all-namespaces --no-headers 2>/dev/null | command grep -cE 'CrashLoopBackOff|Error|ImagePullBackOff')
    printf '  Failing:     %s\n' "$failing"

    printf '  ───────────────────────────────────\n\n'
end
