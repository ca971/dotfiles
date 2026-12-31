# @file        home/dot_config/fish/functions/cdz.fish
# @description cd to the dotfiles directory.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function cdz --description 'cd to the dotfiles directory'
    set -l dir $DOTFILES_DIR
    test -n "$dir"; or set dir $HOME/dev/src/github.com/ca971/dotfiles
    cd $dir
end
