# @file        home/dot_config/fish/functions/proj.fish
# @description Jump to a project directory via FZF selection.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function proj --description 'Jump to a project directory via FZF selection'
    set -l project_dirs "$HOME/Projects" "$HOME/projects" "$HOME/Dev" "$HOME/dev" \
        "$HOME/Code" "$HOME/code" "$HOME/Work" "$HOME/work" "$HOME/src" "$HOME/repos"

    set -l existing_dirs
    for d in $project_dirs
        if test -d "$d"
            set existing_dirs $existing_dirs "$d"
        end
    end

    if test (count $existing_dirs) -eq 0
        echo 'No project directories found' >&2
        return 1
    end

    if not type -q fzf
        echo 'fzf required for interactive project selection' >&2
        return 1
    end

    set -l project (command find $existing_dirs -maxdepth 2 -type d -name .git 2>/dev/null | \
        command sed 's|/\.git$||' | command sort | \
        command fzf --header='📂 Select project' \
            --preview='eza --icons --tree --level=1 --color=always {} 2>/dev/null || ls -la {}' \
            --preview-window='right:40%')

    test -n "$project"; and cd "$project"
end
