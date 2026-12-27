# @file        home/dot_config/fish/functions/docker-orphan-volumes.fish
# @description List orphaned Docker volumes not attached to any container.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function docker-orphan-volumes --description 'List orphaned Docker volumes not attached to any container'
    set -l rt docker
    test -n "$CONTAINER_RUNTIME"; and set rt $CONTAINER_RUNTIME

    command $rt volume ls --filter 'dangling=true' --format 'table {{.Name}}\t{{.Driver}}\t{{.Labels}}'
end
