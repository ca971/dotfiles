# @file        home/dot_config/fish/functions/fileinfo.fish
# @description Show detailed information about a file (type, size, permissions, etc.).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function fileinfo --description 'Show detailed information about a file (type, size, permissions, etc.)'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: fileinfo <file>' >&2
        return 2
    end
    set -l file $argv[1]

    if not test -e "$file"
        echo "Not found: $file" >&2
        return 1
    end

    printf '\n  📄 File Info: %s\n' "$file"
    printf '  ─────────────────────────────────\n'
    printf '  Type:      %s\n' (command file -b "$file")
    printf '  MIME:      %s\n' (command file -b --mime-type "$file")

    # Prefer BSD stat on Darwin unless GNU coreutils stat shadows it.
    set -l bsd_stat 0
    if test (command uname) = Darwin
        set bsd_stat 1
        if command stat --version 2>/dev/null | string match -q '*GNU*'
            set bsd_stat 0
        end
    end

    if test -f "$file"
        set -l size
        if test $bsd_stat -eq 1
            set size (command stat -f%z "$file")
        else
            set size (command stat --printf='%s' "$file")
        end
        set -l human "$size"B
        if type -q numfmt
            set human (command numfmt --to=iec "$size" 2>/dev/null; or echo "$size"B)
        end
        printf '  Size:      %s (%s bytes)\n' "$human" "$size"
        printf '  Lines:     %s\n' (command wc -l < "$file" | string trim)
        printf '  Words:     %s\n' (command wc -w < "$file" | string trim)
        printf '  Encoding:  %s\n' (command file -b --mime-encoding "$file")
    end

    if test $bsd_stat -eq 1
        printf '  Perms:     %s\n' (command stat -f '%Sp (%Lp)' "$file")
        printf '  Owner:     %s:%s\n' (command stat -f '%Su' "$file") (command stat -f '%Sg' "$file")
        printf '  Modified:  %s\n' (command stat -f '%Sm' -t '%Y-%m-%d %H:%M:%S' "$file")
    else
        printf '  Perms:     %s (%s)\n' (command stat --printf='%A' "$file") (command stat --printf='%a' "$file")
        printf '  Owner:     %s:%s\n' (command stat --printf='%U' "$file") (command stat --printf='%G' "$file")
        printf '  Modified:  %s\n' (command stat --printf='%y' "$file" | command cut -d. -f1)
    end

    if test -L "$file"
        printf '  Symlink→:  %s\n' (command readlink -f "$file")
    end

    printf '  ─────────────────────────────────\n\n'
end
