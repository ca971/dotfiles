# @file        home/dot_config/fish/functions/docker-inspect.fish
# @description Show detailed information about a container as formatted JSON.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function docker-inspect --description 'Show detailed information about a container as formatted JSON'
    set -l rt docker
    test -n "$CONTAINER_RUNTIME"; and set rt $CONTAINER_RUNTIME
    set -l container $argv[1]

    if test -z "$container"; and type -q fzf
        set container (command $rt ps -a --format '{{.Names}}\t{{.Status}}' | command fzf --header='🔍 Select container to inspect' | command awk '{print $1}')
    end

    test -n "$container"; or return 1

    if type -q bat
        command $rt inspect "$container" | command bat --language json --style plain
    else if type -q python3
        command $rt inspect "$container" | command python3 -m json.tool
    else
        command $rt inspect "$container" | command cat
    end
end
