# @file        home/dot_config/fish/functions/docker-layers.fish
# @description Show image layer history to debug image size.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function docker-layers --description 'Show image layer history to debug image size'
    set -l rt docker
    test -n "$CONTAINER_RUNTIME"; and set rt $CONTAINER_RUNTIME
    set -l image $argv[1]

    if test -z "$image"
        echo 'Usage: docker-layers <image>' >&2
        return 1
    end

    command $rt history --no-trunc --format 'table {{.Size}}\t{{.CreatedBy}}' "$image"
end
