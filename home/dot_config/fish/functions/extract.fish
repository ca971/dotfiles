# @file        home/dot_config/fish/functions/extract.fish
# @description Extract any archive format automatically (tar.*, zip, 7z, rar, gz, bz2, xz, zst, deb, rpm, iso, dmg).
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function extract --description 'Extract any archive format automatically'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: extract <archive> [target-dir]' >&2
        return 2
    end
    set -l archive $argv[1]
    set -l target_dir .
    if test (count $argv) -ge 2; and test -n "$argv[2]"
        set target_dir $argv[2]
    end

    if not test -f "$archive"
        echo "File not found: $archive" >&2
        return 1
    end

    if not test -d "$target_dir"
        command mkdir -p "$target_dir"
    end

    echo "Extracting: "(command basename -- "$archive")" → $target_dir"

    set -l name (string lower -- (command basename -- "$archive"))
    set -l rpm_status
    switch $name
        case '*.tar.gz' '*.tgz'
            command tar -xzf "$archive" -C "$target_dir"
        case '*.tar.bz2' '*.tbz' '*.tbz2'
            command tar -xjf "$archive" -C "$target_dir"
        case '*.tar.xz' '*.txz'
            command tar -xJf "$archive" -C "$target_dir"
        case '*.tar.zst' '*.tzst'
            command tar --zstd -xf "$archive" -C "$target_dir"
        case '*.tar.lz' '*.tlz'
            command tar --lzip -xf "$archive" -C "$target_dir"
        case '*.tar.lz4'
            command lz4 -dc "$archive" | command tar -xf - -C "$target_dir"
        case '*.tar.lzma'
            command tar --lzma -xf "$archive" -C "$target_dir"
        case '*.tar'
            command tar -xf "$archive" -C "$target_dir"
        case '*.gz'
            command gunzip -k "$archive"
        case '*.bz2'
            command bunzip2 -k "$archive"
        case '*.xz'
            command unxz -k "$archive"
        case '*.zst'
            command unzstd "$archive"
        case '*.lz4'
            command lz4 -d "$archive"
        case '*.lzma'
            command unlzma "$archive"
        case '*.zip' '*.jar' '*.war'
            command unzip "$archive" -d "$target_dir"
        case '*.7z'
            command 7z x "$archive" -o"$target_dir"
        case '*.rar'
            command unrar x "$archive" "$target_dir"
        case '*.cab'
            command cabextract -d "$target_dir" "$archive"
        case '*.deb'
            command dpkg-deb -x "$archive" "$target_dir"
        case '*.rpm'
            set -l archive_abs (path resolve -- "$archive")
            set -l saved_pwd $PWD
            command rpm2cpio "$archive_abs" | begin
                cd "$target_dir"
                and command cpio -idmv
            end
            set rpm_status $status
            cd "$saved_pwd"
        case '*.z'
            command uncompress "$archive"
        case '*.iso'
            command 7z x "$archive" -o"$target_dir" 2>/dev/null
            or echo 'ISO extraction requires 7z' >&2
        case '*.dmg'
            if test (uname) = Darwin
                command hdiutil attach "$archive"
            else
                command 7z x "$archive" -o"$target_dir" 2>/dev/null
            end
        case '*'
            echo "Unknown archive format: $archive" >&2
            return 1
    end

    set -l exit_code $status
    if test -n "$rpm_status"
        set exit_code $rpm_status
    end
    if test $exit_code -eq 0
        echo "Extracted: "(command basename -- "$archive")
    else
        echo "Extraction failed (exit code: $exit_code)" >&2
    end
    return $exit_code
end
