# @file        home/dot_config/fish/functions/git-stage.fish
# @description Interactive file stager — select changed files via FZF to stage.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function git-stage --description 'Interactive file stager — select changed files via FZF to stage'
    if not type -q fzf
        command git add -p
        return
    end

    set -l changed (command git diff --name-only -z --diff-filter=ACMR 2>/dev/null | string split0)
    set -l untracked (command git ls-files -z --others --exclude-standard 2>/dev/null | string split0)

    set -l all $changed $untracked
    if test (count $all) -gt 0
        set all (string match -v -- '' $all)
    end
    if test (count $all) -gt 0
        set all (printf '%s\0' $all | command sort -z | string split0)
    end

    if test (count $all) -eq 0
        echo 'No changes to stage'
        return 0
    end

    set -l selected (printf '%s\0' $all | command fzf --read0 --print0 --multi --header='📝 Select files to stage (Tab to multi-select)' --preview='git diff --color=always -- {} 2>/dev/null || bat --color=always -- {} 2>/dev/null || cat -- {}' --preview-window='right:60%:wrap' | string split0)

    if test (count $selected) -gt 0
        set selected (string match -v -- '' $selected)
    end
    if test (count $selected) -gt 0
        command git add -- $selected
        printf 'Staged %s files\n' (count $selected)
        command git status --short
    end
end
