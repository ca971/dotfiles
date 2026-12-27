# @file        home/dot_config/fish/functions/_dotfiles_compose_ready.fish
# @description Resolve the Docker Compose command into COMPOSE_CMD.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function _dotfiles_compose_ready --description 'Resolve the Docker Compose command into COMPOSE_CMD'
    if functions -q _dotfiles_compose_cmd
        _dotfiles_compose_cmd
        return $status
    end

    if not set -q COMPOSE_CMD[1]
        set -l rt docker
        test -n "$CONTAINER_RUNTIME"; and set rt $CONTAINER_RUNTIME
        if command $rt compose version >/dev/null 2>&1
            set -g COMPOSE_CMD $rt compose
        else if type -q docker-compose
            set -g COMPOSE_CMD docker-compose
        end
    end

    set -q COMPOSE_CMD[1]
end
