# @file        home/dot_config/fish/functions/extract.fish
# @description Extract an archive (tar.*, zip, 7z, rar, gz, bz2, xz).
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function extract --description 'Extract an archive (tar.*, zip, 7z, rar, gz, bz2, xz)'
    if test (count $argv) -ne 1
        echo 'usage: extract <archive>' >&2
        return 2
    end
    set -l archive $argv[1]
    if not test -f "$archive"
        echo "extract: no such file: $archive" >&2
        return 1
    end
    set -l name (string lower -- (basename -- "$archive"))
    switch $name
        case '*.tar' '*.tar.zst'
            tar -xf "$archive"
        case '*.tar.gz' '*.tgz'
            tar -xzf "$archive"
        case '*.tar.bz2' '*.tbz2' '*.tbz'
            tar -xjf "$archive"
        case '*.tar.xz' '*.txz'
            tar -xJf "$archive"
        case '*.zip'
            unzip "$archive"
        case '*.gz'
            gunzip "$archive"
        case '*.bz2'
            bunzip2 "$archive"
        case '*.xz'
            unxz "$archive"
        case '*.7z'
            if type -q 7z
                7z x -- "$archive"
            else
                echo 'extract: install 7z to extract .7z archives' >&2
                return 1
            end
        case '*.rar'
            if type -q 7z
                7z x -- "$archive"
            else if type -q unrar
                unrar x "$archive"
            else
                echo 'extract: install 7z or unrar to extract .rar archives' >&2
                return 1
            end
        case '*'
            echo "extract: unsupported archive type: $name" >&2
            return 1
    end
end
