# @file        home/dot_config/fish/functions/fish_user_key_bindings.fish
# @description Custom fish key bindings (Alt+Z sudo prefix, Ctrl+G edit line).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function fish_user_key_bindings --description 'Custom fish key bindings'
    # Alt+Z — prefix the current command line with `sudo `
    bind alt-z 'commandline -i "sudo "'
    # Ctrl+G — edit the current command line in $EDITOR
    bind ctrl-g edit_command_buffer
end
