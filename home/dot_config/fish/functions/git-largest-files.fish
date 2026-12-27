# @file        home/dot_config/fish/functions/git-largest-files.fish
# @description Show the largest files tracked in Git history.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function git-largest-files --description 'Show the largest files tracked in Git history'
    set -l count 10
    if test (count $argv) -ge 1; and test -n "$argv[1]"
        set count $argv[1]
    end

    printf '\n  📊 Largest files in Git history (top %s)\n\n' "$count"

    set -l listing (command git rev-list --objects --all | command git cat-file --batch-check='%(objecttype) %(objectname) %(objectsize) %(rest)' | command awk '/^blob/{print $3, $4}' | command sort -rn | command head -n $count)
    if test (count $listing) -gt 0
        if type -q numfmt
            printf '%s\n' $listing | command numfmt --to=iec --field=1 2>/dev/null
        else
            printf '%s\n' $listing
        end
    end
end
