# @file        home/dot_config/fish/functions/b64encode.fish
# @description Base64 encode a string or file.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function b64encode --description 'Base64 encode a string or file'
    if test (count $argv) -ge 1; and test "$argv[1]" = -f
        if test (count $argv) -lt 2; or test -z "$argv[2]"
            echo 'usage: b64encode -f <file>' >&2
            return 2
        end
        command base64 <"$argv[2]"
        return
    end
    set -l text "$argv[1]"
    if test -z "$text"
        # Buffer stdin in a temp file: a command substitution inside a piped function does not inherit stdin.
        set -l tmp (command mktemp /tmp/fish-b64encode.XXXXXXXX)
        command cat >"$tmp"
        set text "$(command cat "$tmp")"
        command rm -f "$tmp"
    end
    printf '%s' "$text" | command base64
end
