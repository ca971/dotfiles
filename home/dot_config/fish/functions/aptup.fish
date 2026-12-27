# @file        home/dot_config/fish/functions/aptup.fish
# @description Update and upgrade Debian packages.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function aptup --description 'Update and upgrade Debian packages'
    sudo apt update; and sudo apt upgrade -y
end
