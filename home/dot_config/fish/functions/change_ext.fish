# @file        home/dot_config/fish/functions/change_ext.fish
# @description Change file extensions in bulk.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function change_ext --description 'Change file extensions in bulk'
    if test (count $argv) -lt 2; or test -z "$argv[1]"; or test -z "$argv[2]"
        echo 'usage: change_ext <old_ext> <new_ext> [dir]' >&2
        return 2
    end
    set -l old_ext $argv[1]
    set -l new_ext $argv[2]
    set -l dir $argv[3]
    test -n "$dir"; or set dir .

    set -l count 0
    set -l suffix ".$old_ext"
    for file in "$dir"/*."$old_ext"
        test -e "$file"; or continue
        set -l file_len (string length -- "$file")
        set -l suffix_len (string length -- "$suffix")
        set -l base (string sub -s 1 -l (math $file_len - $suffix_len) -- "$file")
        command mv -- "$file" "$base.$new_ext"
        set count (math $count + 1)
    end
    echo "Renamed $count files: .$old_ext → .$new_ext"
end
