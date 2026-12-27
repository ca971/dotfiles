# @file        home/dot_config/fish/functions/backup.fish
# @description Create a timestamped backup of a file or directory.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function backup --description 'Create a timestamped backup of a file or directory'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: backup <file-or-dir>' >&2
        return 2
    end
    set -l target $argv[1]

    if not test -e "$target"
        echo "Not found: $target" >&2
        return 1
    end

    set -l timestamp (command date '+%Y%m%d_%H%M%S')
    set -l backup_path "$target.bak.$timestamp"

    command cp -a "$target" "$backup_path"
    echo "Backup created: $backup_path"
end
