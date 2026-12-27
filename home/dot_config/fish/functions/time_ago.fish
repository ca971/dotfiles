# @file        home/dot_config/fish/functions/time_ago.fish
# @description Show a human-readable time difference from now.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function time_ago --description 'Show a human-readable time difference from now'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: time_ago <timestamp>' >&2
        return 2
    end
    set -l ts $argv[1]
    set -l now (command date '+%s')
    set -l diff (math $now - $ts)

    if test $diff -lt 60
        printf '%ds ago' $diff
    else if test $diff -lt 3600
        printf '%dm ago' (math --scale=0 $diff / 60)
    else if test $diff -lt 86400
        printf '%dh ago' (math --scale=0 $diff / 3600)
    else if test $diff -lt 604800
        printf '%dd ago' (math --scale=0 $diff / 86400)
    else
        printf '%dw ago' (math --scale=0 $diff / 604800)
    end
end
