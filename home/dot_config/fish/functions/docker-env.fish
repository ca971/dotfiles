# @file        home/dot_config/fish/functions/docker-env.fish
# @description Show environment variables of a running container.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function docker-env --description 'Show environment variables of a running container'
    set -l rt docker
    test -n "$CONTAINER_RUNTIME"; and set rt $CONTAINER_RUNTIME
    set -l container $argv[1]

    if test -z "$container"; and type -q fzf
        set container (command $rt ps --format '{{.Names}}' | command fzf --header='🔧 Select container')
    end

    test -n "$container"; or return 1

    command $rt inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$container" | command sort
end
