# @file        home/dot_config/fish/functions/urldecode.fish
# @description URL-decode a string.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function urldecode --description 'URL-decode a string'
    set -l input "$argv[1]"
    if type -q python3
        command python3 -c 'import sys, urllib.parse; print(urllib.parse.unquote(sys.argv[1]))' "$input" 2>/dev/null
        and return
    end
    printf '%b' "$(string replace -a -- '%' '\\x' "$input")"
end
