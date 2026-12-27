# @file        home/dot_config/fish/functions/confirm.fish
# @description Ask the user for a yes/no confirmation.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function confirm --description 'Ask the user for a yes/no confirmation'
    set -l message 'Are you sure?'
    test -n "$argv[1]"; and set message $argv[1]
    set -l default n
    test -n "$argv[2]"; and set default (string lower -- $argv[2])

    set -l prompt
    if test "$default" = y
        set prompt "$message [Y/n] "
    else
        set prompt "$message [y/N] "
    end

    printf '%s' "$prompt"
    set -l answer ''
    read -l -n 1 answer
    echo

    set -l answer_lower "$(string lower -- "$answer")"
    switch "$answer_lower"
        case y
            return 0
        case n
            return 1
        case ''
            if test "$default" = y
                return 0
            end
            return 1
        case '*'
            return 1
    end
end
