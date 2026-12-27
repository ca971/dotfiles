# @file        home/dot_config/fish/functions/k-resources.fish
# @description Show resource requests and limits for pods.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function k-resources --description 'Show resource requests and limits for pods'
    set -l columns 'NAME:.metadata.name,CPU_REQ:.spec.containers[*].resources.requests.cpu,CPU_LIM:.spec.containers[*].resources.limits.cpu,MEM_REQ:.spec.containers[*].resources.requests.memory,MEM_LIM:.spec.containers[*].resources.limits.memory,STATUS:.status.phase'
    command kubectl get pods -o "custom-columns=$columns" $argv
end
