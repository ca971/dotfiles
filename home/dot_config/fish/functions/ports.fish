# @file        home/dot_config/fish/functions/ports.fish
# @description Show listening TCP ports.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function ports --description 'Show listening TCP ports'
    if type -q lsof
        lsof -nP -iTCP -sTCP:LISTEN
    else if type -q ss
        ss -ltnp
    else
        netstat -an | string match '*LISTEN*'
    end
end
