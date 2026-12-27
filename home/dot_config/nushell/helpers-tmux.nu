# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/helpers-tmux.nu
# @description Nushell port of the tmux helpers (functions/tmux.zsh,
#              functions/remote.zsh, functions/navigation.zsh and
#              home/dot_config/fish/functions/*.fish): resurrect save + stop,
#              remote tmux over ssh/mosh, and per-project tmuxp layouts.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/tmux.zsh, functions/remote.zsh, functions/navigation.zsh,
#              home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

# ── Resurrect ────────────────────────────────────────────────────────────────

# Save the tmux environment with resurrect, then stop the server.
def tks [...args: string] {
    if ($args | is-not-empty) {
        error make {msg: "usage: tks"}
    }
    if (which tmux | is-empty) {
        error make {msg: "tks: tmux is not installed"}
    }
    let sessions = (^tmux list-sessions | complete)
    if $sessions.exit_code != 0 {
        error make {msg: "tks: no tmux server"}
    }
    let save_res = (^tmux show-options -gqv @resurrect-save-script-path | complete)
    let save = if $save_res.exit_code == 0 { $save_res.stdout | str trim } else { "" }
    if (($save | is-not-empty) and ((^test -x $save | complete).exit_code == 0)) {
        ^tmux run-shell $save | complete | ignore
    }
    ^tmux kill-server
}

# ── Remote tmux over ssh / mosh ─────────────────────────────────────────────

# Validate and connect to a remote tmux session over ssh or mosh.
def _remote_tmux_connect [proto: string, host: string, session: string] {
    if (($host | is-empty) or ($host | str starts-with "-")) {
        error make {msg: $"remote: invalid host: ($host)"}
    }
    if not ($session =~ '^[A-Za-z0-9._-]+$') {
        error make {msg: $"remote: invalid session name: ($session)"}
    }

    # Local tmux pane title when invoked from inside tmux.
    let tmux = ($env | get -o TMUX | default "")
    let pane = ($env | get -o TMUX_PANE | default "")
    if (($tmux | is-not-empty) and ($pane | is-not-empty)) {
        ^tmux select-pane -t $pane -T $"($proto) ($host)" | complete | ignore
    }

    if $proto == "ssh" {
        if (which ssh | is-empty) {
            error make {msg: "remote: ssh is not installed"}
        }
        ^ssh -t $host $"tmux new-session -A -s '($session)'"
    } else {
        if (which mosh | is-empty) {
            error make {msg: "remote: mosh is not installed"}
        }
        ^mosh $host -- tmux new-session -A -s $session
    }
}

# ── SSH config host completion ──────────────────────────────────────────────

# List the host aliases from ~/.ssh/config (fish __dotfiles_ssh_hosts port).
def __dotfiles_ssh_hosts [] {
    let cfg = ($env.HOME | path join ".ssh" "config")
    if not ($cfg | path exists) { return [] }
    try {
        open --raw $cfg
        | lines
        | each {|line|
            if ($line =~ '^\s*Host\s+.+') {
                $line | str trim | split row -r '\s+' | skip 1
            } else {
                []
            }
        }
        | flatten
        | where {|host| ($host | is-not-empty) and not ($host =~ '[*?]') }
        | uniq
    } catch { [] }
}

# Command-wide completer for tssh/mssh: host aliases for the first argument.
def __dotfiles_ssh_hosts_complete [token: record, place: record] {
    if (($place.kind? == "positional") and (($place.index? | default 0) == 0)) {
        __dotfiles_ssh_hosts | where {|host| $host | str starts-with $token.text }
    } else {
        []
    }
}

# SSH to a host and attach/create its remote tmux session.
@complete "__dotfiles_ssh_hosts_complete"
def tssh [...args: string] {
    if (($args | length) < 1) or (($args | length) > 2) {
        error make {msg: "usage: tssh <host> [session]"}
    }
    let host = ($args | first)
    let session = if ($args | length) == 2 { $args | last } else { "main" }
    _remote_tmux_connect ssh $host $session
}

# Connect over Mosh and attach/create the remote tmux session.
@complete "__dotfiles_ssh_hosts_complete"
def mssh [...args: string] {
    if (($args | length) < 1) or (($args | length) > 2) {
        error make {msg: "usage: mssh <host> [session]"}
    }
    let host = ($args | first)
    let session = if ($args | length) == 2 { $args | last } else { "main" }
    _remote_tmux_connect mosh $host $session
}

# ── tmuxp project layouts ───────────────────────────────────────────────────

# Resolve an optional project root argument (git root or PWD when omitted).
def _tmuxp_root [root?: any] {
    let raw = ($root | default "" | into string)
    if not ($raw | is-empty) {
        return ($raw | path expand)
    }
    if (which git | is-not-empty) {
        let res = (^git rev-parse --show-toplevel | complete)
        let top = ($res.stdout | str trim)
        if (($res.exit_code == 0) and ($top | is-not-empty)) {
            return $top
        }
    }
    $env.PWD
}

# Copy the default tmuxp workspace to <project>/.tmuxp.yaml.
def tmuxp-init [root?: any] {
    let root = (_tmuxp_root $root)
    let target = ($root | path join ".tmuxp.yaml")
    let xdg_raw = ($env | get -o XDG_CONFIG_HOME | default "")
    let config_home = if ($xdg_raw | is-empty) {
        ($nu.home-dir | path join ".config")
    } else {
        $xdg_raw
    }
    let template = ($config_home | path join "tmux" | path join "templates" | path join "tmuxp-dev.yaml")

    if ($target | path exists) {
        error make {msg: $"tmuxp layout already exists: ($target)"}
    }
    if (^test -f $template | complete).exit_code != 0 {
        error make {msg: $"tmuxp template not found: ($template)"}
    }
    let copied = (^cp $template $target | complete)
    if $copied.exit_code != 0 {
        if ($copied.stderr | is-not-empty) { print -e -n $copied.stderr }
        error make {msg: $"tmuxp: cannot copy template to ($target)"}
    }
    ^chmod 644 $target
    print $"tmuxp layout created: ($target)"
}

# Save the current tmux session layout to the project's .tmuxp.yaml.
def tmuxp-save [root?: any] {
    let root = (_tmuxp_root $root)
    let target = ($root | path join ".tmuxp.yaml")

    if (which tmuxp | is-empty) {
        error make {msg: "tmuxp not installed (run: uv tool install tmuxp)"}
    }
    if (which tmux | is-empty) {
        error make {msg: "tmuxp-save: tmux is required"}
    }
    let session_res = (^tmux display-message -p '#{session_name}' | complete)
    let session = ($session_res.stdout | str trim)
    if (($session_res.exit_code != 0) or ($session | is-empty)) {
        error make {msg: "tmuxp-save must be run inside tmux"}
    }
    let socket_res = (^tmux display-message -p '#{socket_path}' | complete)
    let socket = if $socket_res.exit_code == 0 { $socket_res.stdout | str trim } else { "" }

    let backup = if ($target | path exists) { $"($target).bak" } else { "" }
    if ($backup | is-not-empty) {
        let backed = (^cp $target $backup | complete)
        if $backed.exit_code != 0 {
            error make {msg: $"cannot back up ($target)"}
        }
    }

    let args = if ($socket | is-not-empty) {
        ["-q" "-y" "--force" "-o" $target "-S" $socket $session]
    } else {
        ["-q" "-y" "--force" "-o" $target $session]
    }
    let freeze = (^tmuxp freeze ...$args | complete)
    if $freeze.exit_code != 0 {
        if ($backup | is-not-empty) {
            ^mv $backup $target | complete | ignore
        } else {
            ^rm -f $target | complete | ignore
        }
        if ($freeze.stderr | is-not-empty) { print -e -n $freeze.stderr }
        error make {msg: "tmuxp freeze failed; layout not saved"}
    }
    ^chmod 644 $target
    print $"tmuxp layout saved: ($target)"
}

# Edit the current project's tmuxp layout.
def tmuxp-edit [root?: any] {
    let root = (_tmuxp_root $root)
    let target = ($root | path join ".tmuxp.yaml")
    if (^test -f $target | complete).exit_code != 0 {
        error make {msg: $"no project layout at ($target) \(run: tmuxp-init\)"}
    }
    let editor_raw = ($env | get -o EDITOR | default "")
    let editor = if ($editor_raw | is-empty) { "nvim" } else { $editor_raw }
    if (which $editor | is-empty) {
        error make {msg: $"tmuxp-edit: editor not found: ($editor)"}
    }
    ^$editor $target
}
