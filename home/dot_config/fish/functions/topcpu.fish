# @file        home/dot_config/fish/functions/topcpu.fish
# @description Show the top CPU-consuming processes.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function topcpu --description 'Show the top CPU-consuming processes'
    ps aux --sort=-%cpu | head -20
end
