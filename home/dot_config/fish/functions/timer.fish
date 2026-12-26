# @file        home/dot_config/fish/functions/timer.fish
# @description Countdown with a desktop notification at the end.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function timer --description 'Countdown then notify: timer 5s | 10m | 1h | 90'
    if test (count $argv) -lt 1
        echo 'usage: timer <duration> [message]   e.g. 5s, 10m, 1h, 90' >&2
        return 2
    end
    set -l spec (string lower -- $argv[1])
    set -l seconds 0
    if string match -qr '^[0-9]+$' -- $spec
        set seconds $spec
    else if string match -qr '^([0-9]+h)?([0-9]+m)?([0-9]+s)?$' -- $spec
        set -l h (string match -r '^([0-9]+)h' -- $spec)[2]
        set -l m (string match -r '([0-9]+)m' -- $spec)[2]
        set -l s (string match -r '([0-9]+)s' -- $spec)[2]
        test -n "$h"; and set seconds (math "$seconds + $h * 3600")
        test -n "$m"; and set seconds (math "$seconds + $m * 60")
        test -n "$s"; and set seconds (math "$seconds + $s")
    end
    if test "$seconds" -le 0
        echo "timer: invalid duration: $argv[1]" >&2
        return 2
    end
    set -l message (string join ' ' -- $argv[2..-1])
    test -n "$message"; or set message 'timer done'
    echo "timer: $seconds s — $message"
    sleep $seconds
    notify "$message"
end
