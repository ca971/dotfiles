# @file        home/dot_config/fish/functions/dkprune.fish
# @description Prune unused Docker resources, optionally including volumes.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function dkprune --description 'Prune unused Docker resources, optionally including volumes'
    set -l rt docker
    test -n "$CONTAINER_RUNTIME"; and set rt $CONTAINER_RUNTIME
    set -l with_volumes 0

    switch "$argv[1]"
        case ''
        case --volumes
            set with_volumes 1
        case -h --help
            printf 'Usage: dkprune [--volumes]\n'
            printf '  Removes stopped containers, unused images, networks and build cache.\n'
            printf '  Unused volumes are kept unless --volumes is passed explicitly.\n'
            return 0
        case '*'
            echo 'Usage: dkprune [--volumes]' >&2
            return 2
    end

    printf '\n  🧹 Docker prune\n  ─────────────────\n'
    command $rt system df

    set -l prompt 'Prune unused Docker resources? (volumes are kept)'
    test $with_volumes -eq 1; and set prompt 'Prune unused Docker resources AND all unused volumes?'
    set -l answer ''
    printf '%s [y/N] ' "$prompt"
    read -n 1 -P '' answer
    if not test -t 0
        echo
    end

    if not string match -qi -- y "$answer"
        echo 'Prune cancelled' >&2
        return 1
    end

    if test $with_volumes -eq 1
        command $rt system prune -af --volumes
    else
        command $rt system prune -af
    end
end
