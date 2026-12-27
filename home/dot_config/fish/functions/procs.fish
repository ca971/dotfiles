# @file        home/dot_config/fish/functions/procs.fish
# @description Show the top resource-consuming processes.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function procs --description 'Show the top resource-consuming processes'
    set -l sort_by cpu
    if test (count $argv) -ge 1; and test -n "$argv[1]"
        set sort_by $argv[1]
    end
    set -l count 15
    if test (count $argv) -ge 2; and test -n "$argv[2]"
        set count $argv[2]
    end

    switch $sort_by
        case cpu
            printf '\n  🔥 Top %s Processes by CPU\n\n' "$count"
            if test (uname) = Darwin
                command ps aux -r 2>/dev/null | command head -n (math $count + 1)
            else
                command ps aux --sort=-%cpu 2>/dev/null | command head -n (math $count + 1)
            end
        case mem
            printf '\n  💾 Top %s Processes by Memory\n\n' "$count"
            if test (uname) = Darwin
                command ps aux -m 2>/dev/null | command head -n (math $count + 1)
            else
                command ps aux --sort=-%mem 2>/dev/null | command head -n (math $count + 1)
            end
        case '*'
            echo "Sort by 'cpu' or 'mem'" >&2
            return 1
    end
    printf '\n'
end
