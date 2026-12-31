# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/fish/completions/dot-secrets.fish
# @description Fish completion for the dot-secrets CLI.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         home/dot_config/zsh/completions/_dot-secrets, docs/SECRETS.md
# ═══════════════════════════════════════════════════════════════════════════

complete -c dot-secrets -f -n __fish_use_subcommand -a unlock -d 'Decrypt the vault into the session cache (YubiKey PIN + touch)'
complete -c dot-secrets -f -n __fish_use_subcommand -a lock -d 'Drop the session cache'
complete -c dot-secrets -f -n __fish_use_subcommand -a status -d 'Show lock state and expiry'
complete -c dot-secrets -f -n __fish_use_subcommand -a export -d 'Print the cached env as shell code'
complete -c dot-secrets -f -n __fish_use_subcommand -a run -d 'Run a command with the vault env'
complete -c dot-secrets -f -n __fish_use_subcommand -a get -d 'Print one variable'
complete -c dot-secrets -f -n __fish_use_subcommand -a list -d 'List variable names'
complete -c dot-secrets -f -n __fish_use_subcommand -a edit -d 'Edit the vault (decrypt, $EDITOR, re-encrypt)'
complete -c dot-secrets -f -n __fish_use_subcommand -a check -d 'Validate the vault format'
complete -c dot-secrets -f -n __fish_use_subcommand -a audit -d 'Verify vault integrity and look for plaintext leaks'
complete -c dot-secrets -f -n __fish_use_subcommand -a restore-identity -d 'Rebuild the age identity from plugged YubiKey(s)'

complete -c dot-secrets -n '__fish_seen_subcommand_from unlock export' -l shell -a 'sh zsh bash fish json' -d 'Export syntax'
complete -c dot-secrets -n '__fish_seen_subcommand_from unlock' -l ttl -d 'Cache lifetime (e.g. 8h)'
complete -c dot-secrets -n '__fish_seen_subcommand_from unlock' -l export -d 'Print shell exports to stdout'
complete -c dot-secrets -f -n '__fish_seen_subcommand_from get' -a '(dot-secrets list 2>/dev/null)'
