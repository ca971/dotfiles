# @file        home/dot_config/fish/functions/mkfile.fish
# @description Create a file with content from stdin or argument.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function mkfile --description 'Create a file with content from stdin or argument'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: mkfile <file> [content]' >&2
        return 2
    end
    set -l file $argv[1]
    set -l content ''
    if test (count $argv) -gt 1
        set content (string join ' ' -- $argv[2..-1] | string collect)
    end

    command mkdir -p (command dirname -- "$file")

    if test -n "$content"
        printf '%s\n' "$content" >"$file"
    else
        command touch "$file"
    end
    echo "Created: $file"
end
