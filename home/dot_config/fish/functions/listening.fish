# @file        home/dot_config/fish/functions/listening.fish
# @description List all listening ports with associated processes.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function listening --description 'List all listening ports with associated processes'
    printf '\n  🔌 Listening Ports\n\n'
    if test (command uname) = Darwin
        command lsof -iTCP -sTCP:LISTEN -P -n 2>/dev/null | command awk 'NR==1 || !/^$/{printf "  %-15s %-8s %s\n", $1, $9, $2}'
    else
        if type -q ss
            command ss -tulpn 2>/dev/null | command awk 'NR==1 || /LISTEN/{print "  "$0}'
        end
    end
    printf '\n'
end
