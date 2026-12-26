# @file        home/dot_config/fish/functions/gunwip.fish
# @description Undo the last WIP commit (soft reset).
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function gunwip --description 'Undo the last WIP commit (soft reset)'
    set -l subject (git log -1 --format=%s 2>/dev/null)
    if test "$subject" = '--wip-- [skip ci]'
        git reset HEAD~1
    else
        echo 'gunwip: last commit is not a WIP commit' >&2
        return 1
    end
end
