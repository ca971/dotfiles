# @file        home/dot_config/fish/functions/mkproj.fish
# @description Create a new project directory with standard structure.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function mkproj --description 'Create a new project directory with standard structure'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: mkproj <project-name> [base-dir]' >&2
        return 2
    end
    set -l name $argv[1]
    set -l base "$HOME/Projects"
    test -n "$argv[2]"; and set base $argv[2]

    set -l project_dir "$base/$name"
    command mkdir -p "$project_dir/src" "$project_dir/docs" "$project_dir/tests" "$project_dir/scripts"
    cd "$project_dir"

    if type -q git
        command git init
        printf '# %s\n\n## Getting Started\n' "$name" >README.md
        command git add README.md
        command git commit -m 'chore: initial commit'
    end

    echo "Project created: $project_dir"
end
