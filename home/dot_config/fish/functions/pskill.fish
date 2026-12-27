# @file        home/dot_config/fish/functions/pskill.fish
# @description Kill processes by name (with confirmation).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function pskill --description 'Kill processes by name (with confirmation)'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: pskill <pattern> [signal]' >&2
        return 2
    end
    set -l pattern $argv[1]
    set -l signal 15
    if test (count $argv) -ge 2; and test -n "$argv[2]"
        set signal $argv[2]
    end

    set -l pids (command pgrep -if -- "$pattern" 2>/dev/null)

    if test (count $pids) -eq 0
        echo "No processes matching: $pattern"
        return 0
    end

    printf "  Processes matching '%s':\n\n" "$pattern"
    command ps -p (string join , -- $pids) -o pid,user,%cpu,%mem,comm 2>/dev/null

    read -l -P "\nKill these processes (signal $signal)? [y/N] " answer
    if string match -qi y -- "$answer"
        command kill "-$signal" $pids
        echo "Sent signal $signal to matching processes"
    end
end
