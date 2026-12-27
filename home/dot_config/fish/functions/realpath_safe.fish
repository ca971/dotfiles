# @file        home/dot_config/fish/functions/realpath_safe.fish
# @description Get the absolute/real path of a file or directory.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function realpath_safe --description 'Get the absolute/real path of a file or directory'
    set -l target $argv[1]
    if type -q realpath
        command realpath "$target" 2>/dev/null
    else if type -q grealpath
        command grealpath "$target" 2>/dev/null
    else if test (command uname) = Darwin
        command python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$target" 2>/dev/null
    else
        command readlink -f "$target" 2>/dev/null
        or echo "$target"
    end
end
