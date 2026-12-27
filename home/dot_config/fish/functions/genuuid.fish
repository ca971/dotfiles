# @file        home/dot_config/fish/functions/genuuid.fish
# @description Generate a UUID (alias of uuid).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function genuuid --description 'Generate a UUID (alias of uuid)'
    uuid $argv
end
