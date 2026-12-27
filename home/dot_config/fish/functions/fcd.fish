# @file        home/dot_config/fish/functions/fcd.fish
# @description Fuzzy cd: type a partial path and jump to it.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function fcd --description 'Fuzzy cd: type a partial path and jump to it'
    set -l query "$argv[1]"

    if not type -q fzf
        echo 'fzf required for fuzzy cd' >&2
        return 1
    end

    set -l search_dir .
    test -n "$argv[2]"; and set search_dir $argv[2]

    set -l dir
    if type -q fd
        set dir (command fd --type d --hidden --follow --exclude .git --max-depth 5 . "$search_dir" 2>/dev/null | \
            command fzf --query "$query" \
                --header='📂 Fuzzy cd' \
                --preview='eza --icons --tree --level=1 --color=always {} 2>/dev/null || ls {}')
    else
        set dir (command find "$search_dir" -type d -maxdepth 5 2>/dev/null | \
            command fzf --query "$query" --header='📂 Fuzzy cd')
    end

    test -n "$dir"; and cd "$dir"
end
