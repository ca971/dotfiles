# @file        home/dot_config/fish/functions/upfind.fish
# @description Navigate up to a parent directory by name.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function upfind --description 'Navigate up to a parent directory by name'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: upfind <dir-name>' >&2
        return 2
    end
    set -l target $argv[1]
    set -l dir $PWD

    while test "$dir" != /
        if test (path basename -- "$dir") = "$target"
            cd "$dir"
            return 0
        end
        set dir (path dirname -- "$dir")
    end

    echo "Directory not found in parents: $target" >&2
    return 1
end
