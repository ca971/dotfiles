# @file        home/dot_config/fish/functions/notify.fish
# @description Show a desktop notification (macOS osascript, notify-send).
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function notify --description 'Show a desktop notification'
    set -l message (string join ' ' -- $argv)
    test -n "$message"; or set message notification
    if test (uname) = Darwin
        osascript -e 'on run argv' -e 'display notification (item 1 of argv) with title "fish"' -e 'end run' -- "$message" >/dev/null 2>&1
    else if type -q notify-send
        notify-send fish "$message" >/dev/null 2>&1
    else
        printf '%s\n' "$message"
    end
end
