# @file        home/dot_config/fish/completions/tssh.fish
# @description Fish completion for tssh: ssh config hosts.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

complete -c tssh -f -n __fish_use_subcommand -a '(__dotfiles_ssh_hosts)'
