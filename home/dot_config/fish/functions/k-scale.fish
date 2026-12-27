# @file        home/dot_config/fish/functions/k-scale.fish
# @description Scale a deployment interactively or from arguments.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function k-scale --description 'Scale a deployment interactively or from arguments'
    set -l deploy $argv[1]
    set -l replicas $argv[2]

    if test -z "$deploy"; and type -q fzf
        set deploy (command kubectl get deploy --no-headers -o 'custom-columns=:metadata.name,:spec.replicas' | command fzf --header='📈 Select deployment to scale' | command awk '{print $1}')
    end

    if test -z "$replicas"
        printf 'Replicas: '
        read -P '' replicas
        set replicas (string trim -- "$replicas")
    end

    if test -n "$deploy"; and test -n "$replicas"
        command kubectl scale deployment "$deploy" --replicas="$replicas"
        echo "Scaled $deploy to $replicas replicas" >&2
    end
end
