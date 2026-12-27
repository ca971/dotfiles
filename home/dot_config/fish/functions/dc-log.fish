# @file        home/dot_config/fish/functions/dc-log.fish
# @description Tail logs for a Docker Compose service with follow and timestamps.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function dc-log --description 'Tail logs for a Docker Compose service with follow and timestamps'
    set -l service $argv[1]

    _dotfiles_compose_ready; or begin
        echo 'docker compose is unavailable' >&2
        return 1
    end

    if test -z "$service"; and type -q fzf
        set service (command $COMPOSE_CMD config --services 2>/dev/null | command fzf --header='📋 Select service for logs')
    end

    test -n "$service"; or return 1
    command $COMPOSE_CMD logs -f --timestamps "$service"
end
