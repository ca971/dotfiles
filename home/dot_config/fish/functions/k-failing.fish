# @file        home/dot_config/fish/functions/k-failing.fish
# @description Show all pods in CrashLoopBackOff or Error state.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function k-failing --description 'Show all pods in CrashLoopBackOff or Error state'
    printf '\n  ⚠️  Failing Pods\n\n'
    command kubectl get pods --all-namespaces --field-selector 'status.phase!=Running,status.phase!=Succeeded' -o 'custom-columns=NAMESPACE:.metadata.namespace,NAME:.metadata.name,STATUS:.status.phase,RESTARTS:.status.containerStatuses[*].restartCount' 2>/dev/null
end
