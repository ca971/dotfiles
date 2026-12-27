# @file        home/dot_config/fish/functions/git-changelog.fish
# @description Show a summary of changes between two refs.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function git-changelog --description 'Show a summary of changes between two refs'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: git-changelog <from-ref> [to-ref]' >&2
        return 2
    end
    set -l from $argv[1]
    set -l to HEAD
    if test (count $argv) -ge 2; and test -n "$argv[2]"
        set to $argv[2]
    end

    printf '\n  📝 Changelog: %s → %s\n\n' "$from" "$to"
    command git log --oneline --no-merges "$from..$to" | command awk '{
        type = "other"
        if ($2 ~ /^feat/) type = "✨ Features"
        else if ($2 ~ /^fix/) type = "🐛 Fixes"
        else if ($2 ~ /^docs/) type = "📚 Docs"
        else if ($2 ~ /^refactor/) type = "♻️  Refactor"
        else if ($2 ~ /^chore/) type = "🔧 Chores"
        else if ($2 ~ /^ci/) type = "🔄 CI"
        else if ($2 ~ /^test/) type = "🧪 Tests"
        printf "  %s\n", $0
      }'
end
