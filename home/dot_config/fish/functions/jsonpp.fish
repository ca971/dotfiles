# @file        home/dot_config/fish/functions/jsonpp.fish
# @description Pretty-print JSON from stdin or argument.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function jsonpp --description 'Pretty-print JSON from stdin or argument'
    set -l input "$argv[1]"
    if test -n "$input"; and test -f "$input"
        command python3 -m json.tool <"$input"
    else if test -n "$input"
        printf '%s' "$input" | command python3 -m json.tool
    else
        command python3 -m json.tool
    end
end
