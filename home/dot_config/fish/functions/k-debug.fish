# @file        home/dot_config/fish/functions/k-debug.fish
# @description Debug a pod by running a temporary debugging container.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function k-debug --description 'Debug a pod by running a temporary debugging container'
    set -l pod $argv[1]
    if test -z "$pod"
        echo 'Usage: k-debug <pod> [image]' >&2
        return 1
    end
    set -l image $argv[2]
    test -n "$image"; or set image busybox

    command kubectl debug -it "$pod" --image="$image" --target="$pod"
end
