# @file        home/dot_config/fish/functions/psfind.fish
# @description Find processes by name (case-insensitive).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function psfind --description 'Find processes by name (case-insensitive)'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: psfind <pattern>' >&2
        return 2
    end
    set -l pattern $argv[1]
    command ps aux | command head -n 1
    command ps aux | command grep -iv grep | command grep -i -- "$pattern"
end
