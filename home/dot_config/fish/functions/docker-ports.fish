# @file        home/dot_config/fish/functions/docker-ports.fish
# @description Show the mapped ports of a container.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function docker-ports --description 'Show the mapped ports of a container'
    set -l rt docker
    test -n "$CONTAINER_RUNTIME"; and set rt $CONTAINER_RUNTIME
    set -l container $argv[1]

    if test -z "$container"
        echo 'Usage: docker-ports <container>' >&2
        return 1
    end

    command $rt port "$container"
end
