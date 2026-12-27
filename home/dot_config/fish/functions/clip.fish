# @file        home/dot_config/fish/functions/clip.fish
# @description Copy text to the system clipboard.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function clip --description 'Copy text to the system clipboard'
    set -l text "$argv[1]"
    if test -z "$text"
        # Buffer stdin in a temp file: a command substitution inside a piped function does not inherit stdin.
        set -l tmp (command mktemp /tmp/fish-clip.XXXXXXXX)
        command cat >"$tmp"
        set text "$(command cat "$tmp")"
        command rm -f "$tmp"
    end

    if test (command uname) = Darwin
        printf '%s' "$text" | command pbcopy
    else if test -r /proc/version; and command grep -qi 'microsoft\|wsl' /proc/version 2>/dev/null
        printf '%s' "$text" | command clip.exe
    else if type -q wl-copy
        printf '%s' "$text" | command wl-copy
    else if type -q xclip
        printf '%s' "$text" | command xclip -selection clipboard
    else if type -q xsel
        printf '%s' "$text" | command xsel --clipboard --input
    else
        echo 'No clipboard tool found (install xclip, xsel, or wl-copy)' >&2
        return 1
    end
end
