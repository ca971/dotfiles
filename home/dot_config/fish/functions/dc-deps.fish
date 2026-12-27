# @file        home/dot_config/fish/functions/dc-deps.fish
# @description Show docker-compose service dependency tree.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function dc-deps --description 'Show docker-compose service dependency tree'
    if not test -f docker-compose.yml; and not test -f docker-compose.yaml; and not test -f compose.yml; and not test -f compose.yaml
        echo 'No compose file found in current directory' >&2
        return 1
    end

    _dotfiles_compose_ready; or begin
        echo 'docker compose is unavailable' >&2
        return 1
    end

    command $COMPOSE_CMD config --services 2>/dev/null | command sort
    set -l pipe_status $pipestatus
    set -l failed 0
    for code in $pipe_status
        if test $code -ne 0
            set failed $code
        end
    end
    return $failed
end
