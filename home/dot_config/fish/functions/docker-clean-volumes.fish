# @file        home/dot_config/fish/functions/docker-clean-volumes.fish
# @description Remove all orphaned Docker volumes.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function docker-clean-volumes --description 'Remove all orphaned Docker volumes'
    set -l rt docker
    test -n "$CONTAINER_RUNTIME"; and set rt $CONTAINER_RUNTIME
    set -l answer ''

    printf 'Remove all orphaned Docker volumes? [y/N] '
    read -n 1 -P '' answer
    if not test -t 0
        echo
    end

    if string match -qi -- y "$answer"
        command $rt volume prune -f
        echo 'Orphaned volumes removed' >&2
    end
end
