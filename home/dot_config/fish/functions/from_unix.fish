# @file        home/dot_config/fish/functions/from_unix.fish
# @description Convert a Unix timestamp to a human-readable date.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function from_unix --description 'Convert a Unix timestamp to a human-readable date'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: from_unix <timestamp>' >&2
        return 2
    end
    set -l ts $argv[1]
    if test (command uname) = Darwin
        command date -r "$ts" '+%Y-%m-%d %H:%M:%S'
    else
        command date -d "@$ts" '+%Y-%m-%d %H:%M:%S'
    end
end
