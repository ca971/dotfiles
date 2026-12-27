# @file        home/dot_config/fish/functions/paste_clip.fish
# @description Paste text from the system clipboard.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function paste_clip --description 'Paste text from the system clipboard'
    if test (command uname) = Darwin
        command pbpaste
    else if test -r /proc/version; and command grep -qi 'microsoft\|wsl' /proc/version 2>/dev/null
        command powershell.exe -NoProfile -Command Get-Clipboard 2>/dev/null | command tr -d '\r'
    else if type -q wl-paste
        command wl-paste
    else if type -q xclip
        command xclip -selection clipboard -o
    else if type -q xsel
        command xsel --clipboard --output
    else
        echo 'No clipboard tool found' >&2
        return 1
    end
end
