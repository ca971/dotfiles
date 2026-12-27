# @file        home/dot_config/fish/functions/topmem.fish
# @description Show the top memory-consuming processes.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function topmem --description 'Show the top memory-consuming processes'
    ps aux --sort=-%mem | head -20
end
