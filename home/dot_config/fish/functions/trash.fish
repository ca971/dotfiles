# @file        home/dot_config/fish/functions/trash.fish
# @description Move files to the Trash instead of deleting them.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function trash --description 'Move files to the Trash instead of deleting them'
    if test (count $argv) -eq 0
        echo 'usage: trash <path>...' >&2
        return 2
    end
    set -l trash_dir $HOME/.Trash
    if test (uname) != Darwin
        set trash_dir $XDG_DATA_HOME/Trash/files
    end
    mkdir -p -- $trash_dir
    for path in $argv
        if not test -e "$path"
            echo "trash: no such file: $path" >&2
            continue
        end
        set -l name (basename -- $path)
        set -l target $trash_dir/$name
        set -l n 1
        while test -e "$target"
            set target $trash_dir/$name.$n
            set n (math $n + 1)
        end
        mv -- "$path" "$target"; and echo "trashed: $path → $target"
    end
end
