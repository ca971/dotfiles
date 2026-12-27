# @file        home/dot_config/fish/functions/docker-ip.fish
# @description Show the IP address of a container.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function docker-ip --description 'Show the IP address of a container'
    set -l rt docker
    test -n "$CONTAINER_RUNTIME"; and set rt $CONTAINER_RUNTIME
    set -l container $argv[1]

    if test -z "$container"
        echo 'Usage: docker-ip <container>' >&2
        return 1
    end

    command $rt inspect --format '{{range.NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$container"
end
