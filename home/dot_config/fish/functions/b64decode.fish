# @file        home/dot_config/fish/functions/b64decode.fish
# @description Base64 decode a string.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function b64decode --description 'Base64 decode a string'
    set -l text "$argv[1]"
    if test -z "$text"
        # Buffer stdin in a temp file: a command substitution inside a piped function does not inherit stdin.
        set -l tmp (command mktemp /tmp/fish-b64decode.XXXXXXXX)
        command cat >"$tmp"
        set text "$(command cat "$tmp")"
        command rm -f "$tmp"
    end
    printf '%s' "$text" | command base64 --decode
end
