# @file        home/dot_config/fish/functions/urlencode.fish
# @description URL-encode a string.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function urlencode --description 'URL-encode a string'
    set -l input "$argv[1]"
    if type -q python3
        command python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$input" 2>/dev/null
        and return
    end
    printf '%s' "$input" | command od -An -tx1 | command tr ' ' '%' | command tr -d '\n'
end
