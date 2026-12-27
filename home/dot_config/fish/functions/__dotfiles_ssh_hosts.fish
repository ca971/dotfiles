# @file        home/dot_config/fish/functions/__dotfiles_ssh_hosts.fish
# @description List the host aliases from ~/.ssh/config (for ssh/tssh completion).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function __dotfiles_ssh_hosts --description 'List the host aliases from ~/.ssh/config'
    test -r "$HOME/.ssh/config"; or return
    for line in (cat -- "$HOME/.ssh/config")
        set -l m (string match -r '^\s*Host\s+(.+)$' -- "$line")
        test (count $m) -ge 2; or continue
        for host in (string split ' ' -- $m[2])
            string match -q -- '*[*?]*' $host; and continue
            echo $host
        end
    end
end
