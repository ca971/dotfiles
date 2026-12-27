# @file        home/dot_config/fish/functions/cpfile.fish
# @description Copy a file's content to clipboard.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function cpfile --description 'Copy file contents to the clipboard'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: cpfile <file>' >&2
        return 2
    end
    set -l file $argv[1]
    if test -f "$file"
        command cat "$file" | clip
        echo "File content copied: $file"
    else
        echo "File not found: $file" >&2
        return 1
    end
end
