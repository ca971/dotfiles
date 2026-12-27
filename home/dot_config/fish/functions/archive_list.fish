# @file        home/dot_config/fish/functions/archive_list.fish
# @description List the contents of an archive without extracting.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function archive_list --description 'List the contents of an archive without extracting'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: archive_list <archive>' >&2
        return 2
    end
    set -l archive $argv[1]

    if not test -f "$archive"
        echo "File not found: $archive" >&2
        return 1
    end

    set -l name (string lower -- (command basename -- "$archive"))
    switch $name
        case '*.tar.gz' '*.tgz'
            command tar -tzf "$archive"
        case '*.tar.bz2' '*.tbz' '*.tbz2'
            command tar -tjf "$archive"
        case '*.tar.xz' '*.txz'
            command tar -tJf "$archive"
        case '*.tar.zst' '*.tzst'
            command tar --zstd -tf "$archive"
        case '*.tar'
            command tar -tf "$archive"
        case '*.zip' '*.jar' '*.war'
            command unzip -l "$archive"
        case '*.7z'
            command 7z l "$archive"
        case '*.rar'
            command unrar l "$archive"
        case '*.deb'
            command dpkg-deb --contents "$archive"
        case '*.rpm'
            command rpm -qlp "$archive"
        case '*'
            echo "Unknown format: $archive" >&2
            return 1
    end
end
