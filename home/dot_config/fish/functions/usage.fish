# @file        home/dot_config/fish/functions/usage.fish
# @description Show filesystem usage.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function usage --description 'Show filesystem usage'
    df -h --total 2>/dev/null; or df -h
end
