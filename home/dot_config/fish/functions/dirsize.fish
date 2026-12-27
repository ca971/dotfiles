# @file        home/dot_config/fish/functions/dirsize.fish
# @description Show the size of the current directory.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function dirsize --description 'Show the size of the current directory'
    du -sh . 2>/dev/null
end
