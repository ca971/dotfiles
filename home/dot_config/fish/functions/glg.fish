# @file        home/dot_config/fish/functions/glg.fish
# @description Git log graph, all branches.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function glg --description 'Git log graph, all branches'
    git log --graph --pretty=format:'%C(auto)%h%d %s %C(dim)(%ar) %C(blue)<%an>%Creset' --all $argv
end
