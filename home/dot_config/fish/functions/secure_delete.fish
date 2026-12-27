# @file        home/dot_config/fish/functions/secure_delete.fish
# @description Securely delete a file by overwriting with random data first.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function secure_delete --description 'Securely delete a file by overwriting with random data first'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: secure_delete <file>' >&2
        return 2
    end
    set -l file $argv[1]

    if not test -f "$file"
        echo "File not found: $file" >&2
        return 1
    end

    printf '%s' "Securely delete $file? (UNRECOVERABLE) [y/N] "
    set -l answer ''
    read -l -n 1 answer
    echo
    if not test (string lower -- "$answer") = y
        return 0
    end

    if type -q shred
        command shred -vfz -n 3 "$file"; and command rm -f "$file"
    else
        # -- Fallback: overwrite with random data
        set -l size (command wc -c < "$file" | string trim)
        command dd if=/dev/urandom of="$file" bs=1 count="$size" conv=notrunc 2>/dev/null
        command rm -f "$file"
    end
    echo "Securely deleted: $file"
end
