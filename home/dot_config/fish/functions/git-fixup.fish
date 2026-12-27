# @file        home/dot_config/fish/functions/git-fixup.fish
# @description Fixup a previous commit interactively (select via FZF).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function git-fixup --description 'Fixup a previous commit interactively (select via FZF)'
    if not type -q fzf
        echo 'fzf required for interactive fixup' >&2
        return 1
    end

    set -l commit (command git log --oneline -30 | command fzf --header='🔧 Select commit to fixup' --preview='git show --color=always {1}' | command awk '{print $1}')

    if test -n "$commit"
        command git commit --fixup "$commit"
        echo "Fixup commit created for: $commit"
        read -l -P 'Auto-squash now? [y/N] ' answer
        if string match -qi y -- "$answer"
            command git rebase -i --autosquash "$commit^"
        end
    end
end
