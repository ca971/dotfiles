# @file        home/dot_config/fish/functions/swap.fish
# @description Swap the names of two files.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function swap --description 'Swap the names of two files'
    if test (count $argv) -lt 2; or test -z "$argv[1]"; or test -z "$argv[2]"
        echo 'usage: swap <file1> <file2>' >&2
        return 2
    end
    set -l a $argv[1]
    set -l b $argv[2]

    if not test -e "$a"; or not test -e "$b"
        echo 'Both files must exist' >&2
        return 1
    end

    set -l tmp (command mktemp "$a.swap.XXXXXX")
    command mv "$a" "$tmp"
    command mv "$b" "$a"
    command mv "$tmp" "$b"
    echo "Swapped: $a ↔ $b"
end
