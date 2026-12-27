# @file        home/dot_config/fish/functions/k-restart.fish
# @description Restart a deployment (rolling restart).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function k-restart --description 'Restart a deployment (rolling restart)'
    set -l deploy $argv[1]

    if test -z "$deploy"; and type -q fzf
        set deploy (command kubectl get deploy --no-headers -o 'custom-columns=:metadata.name' | command fzf --header='🔄 Select deployment to restart')
    end

    if test -n "$deploy"
        command kubectl rollout restart deployment "$deploy"
        echo "Rolling restart: $deploy" >&2
        command kubectl rollout status deployment "$deploy"
    end
end
