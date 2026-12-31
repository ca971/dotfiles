# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/fish/completions/dot.fish
# @description Fish completion for the v3 dot CLI.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         home/dot_config/zsh/completions/_dot, docs/DOT.md
# ═══════════════════════════════════════════════════════════════════════════

complete -c dot -f -n __fish_use_subcommand -a 'help h' -d 'Show the dot help page'
complete -c dot -f -n __fish_use_subcommand -a 'version v' -d 'Print the CLI version'
complete -c dot -f -n __fish_use_subcommand -a 'status st info i' -d 'Short git and theme summary'
complete -c dot -f -n __fish_use_subcommand -a 'doctor doc dr' -d 'Run just doctor'
complete -c dot -f -n __fish_use_subcommand -a check -d 'Run just check'
complete -c dot -f -n __fish_use_subcommand -a plan -d 'Run just plan'
complete -c dot -f -n __fish_use_subcommand -a apply -d 'Run just apply'
complete -c dot -f -n __fish_use_subcommand -a 'generate gen g' -d 'Run just generate'
complete -c dot -f -n __fish_use_subcommand -a 'update up' -d 'Fetch, fast-forward, regenerate, apply and verify'
complete -c dot -f -n __fish_use_subcommand -a 'theme th' -d 'List, preview or switch a Starship theme'
complete -c dot -f -n __fish_use_subcommand -a 'local lo' -d 'Manage machine-local overrides (SSOT ~/dev/src/github.com/ca971/dotfiles/local)'
complete -c dot -f -n '__fish_seen_subcommand_from local lo; and test (count (commandline -opc)) -eq 2' -a 'status st list ls path init validate check doctor edit e backup restore'
complete -c dot -f -n __fish_use_subcommand -a 'edit e' -d 'Open a repository path in the editor'
complete -c dot -f -n __fish_use_subcommand -a path -d 'Delegate to pathshow'
complete -c dot -f -n __fish_use_subcommand -a cheatsheet -d 'Delegate to dotfiles-cheatsheet'
complete -c dot -f -n __fish_use_subcommand -a cd -d 'Print the dotfiles repository path'

complete -c dot -f -n '__fish_seen_subcommand_from theme th; and test (count (commandline -opc)) -eq 2' -a 'powerline minimal nerd list ls l preview p palette pal separator sep'
complete -c dot -f -n '__fish_seen_subcommand_from theme th; and test (count (commandline -opc)) -eq 3; and contains -- (commandline -opc)[3] powerline nerd palette pal' -a 'catppuccin_mocha catppuccin_macchiato catppuccin_frappe catppuccin_latte tokyonight gruvbox_material nord rose_pine kanagawa everforest solarized_osaka nvim_statusline'
complete -c dot -f -n '__fish_seen_subcommand_from theme th; and test (count (commandline -opc)) -eq 3; and contains -- (commandline -opc)[3] separator sep' -a 'slant powerline round'
complete -c dot -f -n '__fish_seen_subcommand_from theme th; and test (count (commandline -opc)) -eq 4; and contains -- (commandline -opc)[3] powerline nerd' -a 'slant powerline round'
complete -c dot -n '__fish_seen_subcommand_from path' -a '--check --raw --help -h'
complete -c dot -f -n '__fish_seen_subcommand_from update up' -a '--dry-run --help -h'
complete -c dot -F -n '__fish_seen_subcommand_from edit e'
