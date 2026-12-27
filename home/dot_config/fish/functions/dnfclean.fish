# @file        home/dot_config/fish/functions/dnfclean.fish
# @description Clean up Fedora packages.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function dnfclean --description 'Clean up Fedora packages'
    sudo dnf clean all; and sudo dnf autoremove -y
end
