# @file        home/dot_config/fish/functions/rn.fish
# @description Show the current date, time and calendar.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function rn --description 'Show the current date, time and calendar'
    date '+%Y-%m-%d %H:%M:%S %Z'
    cal
end
