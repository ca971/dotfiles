# @file        home/dot_config/fish/functions/k-events.fish
# @description Show events for a specific pod (sorted by time).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function k-events --description 'Show events for a specific pod (sorted by time)'
    set -l pod $argv[1]

    if test -n "$pod"
        command kubectl get events --sort-by=.lastTimestamp --field-selector "involvedObject.name=$pod" 2>/dev/null
        or command kubectl get events --sort-by=.lastTimestamp | command grep -i "$pod"
    else
        command kubectl get events --sort-by=.lastTimestamp | command tail -30
    end
end
