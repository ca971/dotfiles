# @file        home/dot_config/fish/functions/dc-run.fish
# @description Run a one-off command in a Docker Compose service.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function dc-run --description 'Run a one-off command in a Docker Compose service'
    set -l service $argv[1]
    if test -z "$service"
        echo 'Usage: dc-run <service> <command>' >&2
        return 1
    end
    set -l cmd $argv[2..-1]

    _dotfiles_compose_ready; or begin
        echo 'docker compose is unavailable' >&2
        return 1
    end

    command $COMPOSE_CMD run --rm "$service" $cmd
end
