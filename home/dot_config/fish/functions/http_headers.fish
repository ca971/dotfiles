# @file        home/dot_config/fish/functions/http_headers.fish
# @description Show HTTP response headers for a URL.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function http_headers --description 'Show HTTP response headers for a URL'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: http_headers <url>' >&2
        return 2
    end
    set -l url $argv[1]

    command curl -sSI -o /dev/null -w '%{http_code}' "$url" 2>/dev/null
    echo
    command curl -sSI "$url" 2>/dev/null | if type -q bat
        command bat --language http --plain
    else
        command cat
    end
end
