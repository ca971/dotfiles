# @file        home/dot_config/fish/functions/port_check.fish
# @description Test TCP connectivity to a host and port.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function port_check --description 'Test TCP connectivity to a host and port'
    if test (count $argv) -lt 2; or test -z "$argv[1]"; or test -z "$argv[2]"
        echo 'usage: port_check <host> <port> [timeout]' >&2
        return 2
    end
    set -l host $argv[1]
    set -l port $argv[2]
    set -l timeout $argv[3]
    test -n "$timeout"; or set timeout 5

    if _dotfiles_tcp_probe "$host" "$port" "$timeout"
        printf '  ✅ %s:%s is reachable\n' "$host" "$port"
        return 0
    else
        printf '  ❌ %s:%s is unreachable\n' "$host" "$port"
        return 1
    end
end
