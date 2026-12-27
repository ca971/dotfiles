# @file        home/dot_config/fish/functions/aptfull.fish
# @description Update and full-upgrade Debian packages.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function aptfull --description 'Update and full-upgrade Debian packages'
    sudo apt update; and sudo apt full-upgrade -y
end
