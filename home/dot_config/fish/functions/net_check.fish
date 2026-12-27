# @file        home/dot_config/fish/functions/net_check.fish
# @description Check connectivity to common services.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function net_check --description 'Check connectivity to common services'
    printf '\n  🌐 Connectivity Check\n'
    printf '  ─────────────────────────────────\n'

    set -l services DNS=8.8.8.8:53 HTTP=google.com:80 HTTPS=google.com:443 GitHub=github.com:443
    for service in $services
        set -l pair (string split -m 1 '=' -- $service)
        set -l name $pair[1]
        set -l host_port (string split -m 1 ':' -- $pair[2])
        set -l host $host_port[1]
        set -l port $host_port[2]
        printf '  %-10s ' $name
        if _dotfiles_tcp_probe "$host" "$port" 5
            printf '✅ OK\n'
        else
            printf '❌ FAIL\n'
        end
    end

    printf '  ─────────────────────────────────\n\n'
end
