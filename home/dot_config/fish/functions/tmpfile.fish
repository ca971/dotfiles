# @file        home/dot_config/fish/functions/tmpfile.fish
# @description Create a temporary file and open it in the editor.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function tmpfile --description 'Create a temporary file and open it in the editor'
    set -l ext $argv[1]
    test -n "$ext"; or set ext txt
    set -l tmp (command mktemp "/tmp/scratch-XXXXXX.$ext")
    set -l editor $EDITOR
    test -n "$editor"; or set editor nvim
    command "$editor" "$tmp"
    printf '%s\n' "$tmp"
end
