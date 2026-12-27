# @file        home/dot_config/fish/functions/net_connections.fish
# @description Show active network connections summary.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function net_connections --description 'Show active network connections summary'
    printf '\n  🔗 Active Connections\n\n'
    if test (command uname) = Darwin
        command netstat -an 2>/dev/null | command awk '/^tcp/{states[$6]++} END {for (s in states) printf "  %-15s %d\n", s, states[s]}' | command sort
    else
        if type -q ss
            command ss -s 2>/dev/null
        end
    end
    printf '\n'
end
