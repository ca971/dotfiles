# @file        home/dot_config/fish/functions/compress.fish
# @description Create an archive from files/directories.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function compress --description 'Create an archive from files/directories'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: compress <output-file> <files...>' >&2
        return 2
    end
    set -l output $argv[1]
    set -l sources $argv[2..-1]

    if test (count $sources) -eq 0
        echo 'No source files specified' >&2
        return 1
    end

    echo "Creating archive: $output"

    set -l name (string lower -- (command basename -- "$output"))
    switch $name
        case '*.tar.gz' '*.tgz'
            command tar -czf "$output" $sources
        case '*.tar.bz2' '*.tbz'
            command tar -cjf "$output" $sources
        case '*.tar.xz' '*.txz'
            command tar -cJf "$output" $sources
        case '*.tar.zst' '*.tzst'
            command tar --zstd -cf "$output" $sources
        case '*.tar'
            command tar -cf "$output" $sources
        case '*.zip'
            command zip -r "$output" $sources
        case '*.7z'
            command 7z a "$output" $sources
        case '*.gz'
            if test (count $sources) -eq 1; and test -f "$sources[1]"
                command gzip -k "$sources[1]"; and command mv "$sources[1].gz" "$output"
            else
                echo 'gz format supports only a single file' >&2
                return 1
            end
        case '*.bz2'
            if test (count $sources) -eq 1; and test -f "$sources[1]"
                command bzip2 -k "$sources[1]"; and command mv "$sources[1].bz2" "$output"
            else
                echo 'bz2 format supports only a single file' >&2
                return 1
            end
        case '*.xz'
            if test (count $sources) -eq 1; and test -f "$sources[1]"
                command xz -k "$sources[1]"; and command mv "$sources[1].xz" "$output"
            else
                echo 'xz format supports only a single file' >&2
                return 1
            end
        case '*.zst'
            if test (count $sources) -eq 1; and test -f "$sources[1]"
                command zstd "$sources[1]" -o "$output"
            else
                echo 'zst format supports only a single file' >&2
                return 1
            end
        case '*'
            echo "Unknown archive format: $output" >&2
            return 1
    end

    set -l exit_code $status
    if test $exit_code -eq 0
        set -l size 0
        if test (uname) = Darwin
            set size (command stat -f%z "$output" 2>/dev/null)
        else
            set size (command stat --printf='%s' "$output" 2>/dev/null)
        end
        test -n "$size"; or set size (command stat -c%s "$output" 2>/dev/null)
        test -n "$size"; or set size 0
        set -l human "$size"B
        if test "$size" -gt 1048576
            set human (math "$size / 1048576")MB
        else if test "$size" -gt 1024
            set human (math "$size / 1024")KB
        end
        echo "Created: $output ($human)"
    end
    return $exit_code
end
