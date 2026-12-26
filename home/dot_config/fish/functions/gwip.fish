# @file        home/dot_config/fish/functions/gwip.fish
# @description Create a quick WIP commit (no hooks).
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function gwip --description 'Create a quick WIP commit (no hooks)'
    git add -A
    and git commit --no-verify -m '--wip-- [skip ci]'
end
