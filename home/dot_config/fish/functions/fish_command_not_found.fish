# @file        home/dot_config/fish/functions/fish_command_not_found.fish
# @description Unknown-command handler that hints at the package manager.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function fish_command_not_found
    set -l cmd $argv[1]
    printf 'fish: Unknown command: %s\n' $cmd >&2
    if type -q brew
        printf '       hint: brew install %s\n' $cmd >&2
    else if type -q apt
        printf '       hint: sudo apt install %s\n' $cmd >&2
    else if type -q dnf
        printf '       hint: sudo dnf install %s\n' $cmd >&2
    else if type -q pacman
        printf '       hint: sudo pacman -S %s\n' $cmd >&2
    end
end
