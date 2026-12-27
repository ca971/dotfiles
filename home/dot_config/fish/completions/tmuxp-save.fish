# @file        home/dot_config/fish/completions/tmuxp-save.fish
# @description Fish completion for tmuxp-save: project directories.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

complete -c tmuxp-save -f -a '(__fish_complete_directories)'
