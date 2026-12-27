# @file        home/dot_config/fish/functions/psg.fish
# @description Search processes (ps aux | grep -i).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function psg --description 'Search processes (ps aux | grep -i)'
    ps aux | grep -v grep | grep -i $argv
end
