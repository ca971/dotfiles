# @file        home/dot_config/fish/functions/brewup.fish
# @description Update, upgrade and clean up Homebrew.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function brewup --description 'Update, upgrade and clean up Homebrew'
    brew update; and brew upgrade; and brew cleanup --prune=7
end
