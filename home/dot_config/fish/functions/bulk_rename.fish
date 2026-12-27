# @file        home/dot_config/fish/functions/bulk_rename.fish
# @description Bulk rename files using a pattern (find + sed).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function bulk_rename --description 'Bulk rename files using a pattern (find + sed)'
    if test (count $argv) -lt 2; or test -z "$argv[1]"; or test -z "$argv[2]"
        echo 'usage: bulk_rename <search> <replace> [dir]' >&2
        return 2
    end
    set -l search $argv[1]
    set -l replace $argv[2]
    set -l dir $argv[3]
    test -n "$dir"; or set dir .

    set -l files (command find "$dir" -maxdepth 1 -name "*$search*" -not -name '.*' 2>/dev/null)

    if test (count $files) -eq 0
        echo "No files matching: *$search*"
        return 0
    end

    printf '  Files to rename:\n'
    for f in $files
        set -l newname (string replace -a -- "$search" "$replace" "$f")
        printf '    %s → %s\n' (command basename -- "$f") (command basename -- "$newname")
    end

    printf '%s' 'Apply rename? [y/N] '
    set -l answer ''
    read -l -n 1 answer
    echo
    if not test (string lower -- "$answer") = y
        return 0
    end

    for f in $files
        set -l newname (string replace -a -- "$search" "$replace" "$f")
        command mv -- "$f" "$newname"
    end
    echo 'Rename complete'
end
