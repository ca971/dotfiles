# @file        home/dot_config/fish/functions/whois_port.fish
# @description Show which process is listening on a given port.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function whois_port --description 'Show which process is listening on a given port'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: whois_port <port>' >&2
        return 2
    end
    set -l port $argv[1]

    if test (command uname) = Darwin
        command lsof -i ":$port" -P -n 2>/dev/null | command head -10
    else
        if type -q ss
            command ss -tulpn 2>/dev/null | command grep ":$port"
            or command netstat -tulpn 2>/dev/null | command grep ":$port"
        else
            command netstat -tulpn 2>/dev/null | command grep ":$port"
        end
    end
end
