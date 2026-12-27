# @file        home/dot_config/fish/functions/clip-secure.fish
# @description Copy to clipboard and auto-clear after N seconds.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function clip-secure --description 'Copy to clipboard and auto-clear after N seconds'
    set -l text "$argv[1]"
    if test -z "$text"
        # Buffer stdin in a temp file: a command substitution inside a piped function does not inherit stdin.
        set -l tmp (command mktemp /tmp/fish-clip-secure.XXXXXXXX)
        command cat >"$tmp"
        set text "$(command cat "$tmp")"
        command rm -f "$tmp"
    end
    set -l timeout 30
    if test (count $argv) -ge 2; and test -n "$argv[2]"
        set timeout $argv[2]
    end

    clip "$text"
    printf 'Copied to clipboard (auto-clears in %ss)\n' "$timeout"

    begin
        sleep $timeout
        set -l current "$(paste_clip 2>/dev/null; printf 'x')"
        set -l expected "$text"'x'
        if test "$current" = "$expected"
            if test (command uname) = Darwin
                printf '' | command pbcopy
            else if test -r /proc/version; and command grep -qi 'microsoft\|wsl' /proc/version 2>/dev/null
                printf '' | command clip.exe
            else if type -q wl-copy
                command wl-copy --clear
            else if type -q xclip
                printf '' | command xclip -selection clipboard
            else if type -q xsel
                printf '' | command xsel --clipboard --input
            end
        end
    end &
end
