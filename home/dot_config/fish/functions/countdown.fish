# @file        home/dot_config/fish/functions/countdown.fish
# @description Show a countdown timer.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function countdown --description 'Show a countdown timer'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: countdown <seconds> [message]' >&2
        return 2
    end
    set -l secs $argv[1]
    set -l msg "Time's up!"
    if test (count $argv) -ge 2; and test -n "$argv[2]"
        set msg $argv[2]
    end

    while test $secs -gt 0
        printf '\r  ⏱  %02d:%02d ' (math --scale=0 $secs / 60) (math $secs % 60)
        sleep 1
        set secs (math $secs - 1)
    end
    printf '\r  🔔 %s\n' "$msg"
end
