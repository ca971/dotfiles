# @file        home/dot_config/fish/functions/cpwd.fish
# @description Copy the current working directory path to clipboard.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function cpwd --description 'Copy the current working directory path to clipboard'
    printf '%s' "$PWD" | clip
    echo "Copied to clipboard: $PWD"
end
