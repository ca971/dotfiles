# @file        home/dot_config/fish/functions/compare.fish
# @description Compare two files side by side (using diff/delta).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function compare --description 'Compare two files side by side (using diff/delta)'
    if test (count $argv) -lt 2; or test -z "$argv[1]"; or test -z "$argv[2]"
        echo 'usage: compare <file1> <file2>' >&2
        return 2
    end
    set -l a $argv[1]
    set -l b $argv[2]

    if type -q delta
        command delta "$a" "$b"
    else if type -q bat
        command diff -u "$a" "$b" | command bat --language diff
    else
        command diff -u --color "$a" "$b"
    end
end
