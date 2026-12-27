# @file        home/dot_config/fish/functions/archive_info.fish
# @description Show archive information (size, format, file count).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function archive_info --description 'Show archive information (size, format, file count)'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: archive_info <archive>' >&2
        return 2
    end
    set -l archive $argv[1]

    if not test -f "$archive"
        echo "File not found: $archive" >&2
        return 1
    end

    set -l size 0
    if test (uname) = Darwin
        set size (command stat -f%z "$archive" 2>/dev/null)
    else
        set size (command stat --printf='%s' "$archive" 2>/dev/null)
    end
    test -n "$size"; or set size (command stat -c%s "$archive" 2>/dev/null)
    test -n "$size"; or set size 0

    set -l file_count (archive_list "$archive" 2>/dev/null | command wc -l | string trim)

    set -l human
    if type -q numfmt
        set human (command numfmt --to=iec "$size" 2>/dev/null)
    end
    test -n "$human"; or set human "$size"B

    printf '\n  📦 Archive Info\n'
    printf '  ─────────────────────────\n'
    printf '  File:    %s\n' (command basename -- "$archive")
    printf '  Size:    %s\n' "$human"
    printf '  Files:   %s\n' "$file_count"
    printf '  Format:  %s\n' (string replace -r '^.*\.' '' -- "$archive")
    printf '  ─────────────────────────\n\n'
end
