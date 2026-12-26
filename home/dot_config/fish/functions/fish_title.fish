# @file        home/dot_config/fish/functions/fish_title.fish
# @description Terminal title: the running command, else the abbreviated cwd.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function fish_title --description 'Terminal title: running command or abbreviated cwd'
    set -l prefix
    set -q SSH_CONNECTION; and set prefix (hostname -s)': '
    if test "$argv[1]" != fish
        echo $prefix$argv[1]
    else
        echo $prefix(prompt_pwd)
    end
end
