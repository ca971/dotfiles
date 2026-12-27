# @file        home/dot_config/fish/functions/aptclean.fish
# @description Clean up Debian packages.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function aptclean --description 'Clean up Debian packages'
    sudo apt autoremove -y; and sudo apt autoclean
end
