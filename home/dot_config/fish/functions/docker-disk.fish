# @file        home/dot_config/fish/functions/docker-disk.fish
# @description Show total disk usage by Docker.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function docker-disk --description 'Show total disk usage by Docker'
    set -l rt docker
    test -n "$CONTAINER_RUNTIME"; and set rt $CONTAINER_RUNTIME

    command $rt system df -v
end
