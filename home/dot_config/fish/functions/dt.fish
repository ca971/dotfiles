# @file        home/dot_config/fish/functions/dt.fish
# @description cd to the dotfiles repository (ghq canonical clone).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function dt --description 'cd to the dotfiles repository'
    set -l dev $DEV_HOME
    test -n "$dev"; or set dev $HOME/dev
    cd $dev/src/github.com/ca971/dotfiles
end
