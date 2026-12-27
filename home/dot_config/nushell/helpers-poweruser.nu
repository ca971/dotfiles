# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/helpers-poweruser.nu
# @description Nushell port of the power-user fish helpers (and their zsh
#              originals): directory creation, timers, notifications, trash,
#              HTTP status lookup, NATO spelling, WIP commits, ports and IP.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         home/dot_config/fish/functions/, functions/_helpers.zsh,
#              functions/network.zsh
# ═══════════════════════════════════════════════════════════════════════════

# ── Directory helpers ────────────────────────────────────────────────────────

# Create a directory and cd into it.
def --env mkcd [...dirs: string] {
    if ($dirs | length) != 1 {
        error make {msg: "usage: mkcd <dir>"}
    }
    let raw = ($dirs | first)
    # External commands do not get fish-style tilde expansion; resolve it here.
    let dir = if ($raw | is-empty) { $raw } else { $raw | path expand }
    let made = (^mkdir -p -- $dir | complete)
    if $made.exit_code != 0 {
        if ($made.stderr | is-not-empty) { print -e -n $made.stderr }
        error make {msg: $"mkcd: cannot create directory: ($dir)"}
    }
    cd $dir
}

# Create a temporary directory and cd into it.
def --env tempd [] {
    let base_raw = ($env | get -o TMPDIR | default "")
    let base = if ($base_raw | is-empty) { "/tmp" } else { $base_raw }
    let template = ($base | path join "tempd.XXXXXX")
    let made = (^mktemp -d $template | complete)
    if $made.exit_code != 0 {
        if ($made.stderr | is-not-empty) { print -e -n $made.stderr }
        error make {msg: "tempd: mktemp failed"}
    }
    let dir = ($made.stdout | str trim)
    cd $dir
    $dir
}

# ── Timer / notifications ────────────────────────────────────────────────────

# Countdown then notify: timer 5s | 10m | 1h | 90
def timer [...args: string] {
    if ($args | is-empty) {
        error make {msg: "usage: timer <duration> [message]   e.g. 5s, 10m, 1h, 90"}
    }
    let raw_spec = ($args | first)
    let spec = ($raw_spec | str lowercase)
    mut seconds = 0
    if ($spec =~ '^[0-9]+$') {
        $seconds = ($spec | into int)
    } else if (($spec | is-not-empty) and ($spec =~ '^(?:[0-9]+h)?(?:[0-9]+m)?(?:[0-9]+s)?$')) {
        let parsed = ($spec | parse -r '^(?:(?<h>[0-9]+)h)?(?:(?<m>[0-9]+)m)?(?:(?<s>[0-9]+)s)?$' | first)
        let h = ($parsed | get -o h | default "" | into string)
        let m = ($parsed | get -o m | default "" | into string)
        let s = ($parsed | get -o s | default "" | into string)
        let h_sec = if ($h | is-empty) { 0 } else { ($h | into int) * 3600 }
        let m_sec = if ($m | is-empty) { 0 } else { ($m | into int) * 60 }
        let s_sec = if ($s | is-empty) { 0 } else { ($s | into int) }
        $seconds = ($h_sec + $m_sec + $s_sec)
    }
    if $seconds <= 0 {
        error make {msg: $"timer: invalid duration: ($raw_spec)"}
    }
    let message_raw = ($args | skip 1 | str join " ")
    let message = if ($message_raw | is-empty) { "timer done" } else { $message_raw }
    print $"timer: ($seconds) s — ($message)"
    sleep ($seconds * 1sec)
    notify $message
}

# Show a desktop notification (macOS osascript, notify-send, or stdout).
def notify [...message: string] {
    let joined = ($message | str join " ")
    let text = if ($joined | is-empty) { "notification" } else { $joined }
    if $nu.os-info.name == "macos" {
        ^osascript -e 'on run argv' -e 'display notification (item 1 of argv) with title "nushell"' -e 'end run' -- $text | complete | ignore
    } else if (which notify-send | is-not-empty) {
        ^notify-send nushell $text | complete | ignore
    } else {
        print $text
    }
}

# ── Trash ────────────────────────────────────────────────────────────────────

# Move files to the Trash instead of deleting them.
def trash [...paths: string] {
    if ($paths | is-empty) {
        error make {msg: "usage: trash <path>..."}
    }
    let data_home_raw = ($env | get -o XDG_DATA_HOME | default "")
    let data_home = if ($data_home_raw | is-empty) {
        ($nu.home-dir | path join ".local" | path join "share")
    } else {
        $data_home_raw
    }
    let trash_dir = if $nu.os-info.name == "macos" {
        ($nu.home-dir | path join ".Trash")
    } else {
        ($data_home | path join "Trash" | path join "files")
    }
    let mk = (^mkdir -p -- $trash_dir | complete)
    if $mk.exit_code != 0 {
        if ($mk.stderr | is-not-empty) { print -e -n $mk.stderr }
        error make {msg: $"trash: cannot create trash directory: ($trash_dir)"}
    }

    for p in $paths {
        if not ($p | path exists) {
            print -e $"trash: no such file: ($p)"
            continue
        }
        let name = ($p | path basename)
        mut target = ($trash_dir | path join $name)
        mut n = 1
        while ($target | path exists) {
            $target = ($trash_dir | path join $"($name).($n)")
            $n += 1
        }
        let moved = (^mv -- $p $target | complete)
        if $moved.exit_code == 0 {
            print $"trashed: ($p) → ($target)"
        } else if ($moved.stderr | is-not-empty) {
            print -e -n $moved.stderr
        }
    }
}

# ── Small lookups ────────────────────────────────────────────────────────────

# Look up an HTTP status code.
def httpstatus [...codes: string] {
    if ($codes | length) != 1 {
        error make {msg: "usage: httpstatus <code>"}
    }
    let code = ($codes | first)
    match $code {
        "200" => "200 OK"
        "201" => "201 Created"
        "202" => "202 Accepted"
        "204" => "204 No Content"
        "301" => "301 Moved Permanently"
        "302" => "302 Found"
        "304" => "304 Not Modified"
        "307" => "307 Temporary Redirect"
        "308" => "308 Permanent Redirect"
        "400" => "400 Bad Request"
        "401" => "401 Unauthorized"
        "403" => "403 Forbidden"
        "404" => "404 Not Found"
        "405" => "405 Method Not Allowed"
        "409" => "409 Conflict"
        "410" => "410 Gone"
        "418" => "418 I'm a teapot"
        "422" => "422 Unprocessable Content"
        "429" => "429 Too Many Requests"
        "500" => "500 Internal Server Error"
        "501" => "501 Not Implemented"
        "502" => "502 Bad Gateway"
        "503" => "503 Service Unavailable"
        "504" => "504 Gateway Timeout"
        _ => { error make {msg: $"httpstatus: unknown code: ($code)"} }
    }
}

# Spell text with the NATO phonetic alphabet.
def nato [...words: string] {
    let alphabet = "abcdefghijklmnopqrstuvwxyz"
    let names = [alpha bravo charlie delta echo foxtrot golf hotel india juliett kilo lima mike november oscar papa quebec romeo sierra tango uniform victor whiskey xray yankee zulu]
    let text = ($words | str join "" | str lowercase)
    if ($text | is-empty) { return }
    let lines = ($text | split chars | each {|c|
        if $c == " " {
            ""
        } else {
            let idx = ($alphabet | str index-of $c)
            if $idx < 0 { $c } else { $names | get $idx }
        }
    })
    $lines | str join (char nl)
}

# Show the current date, time and calendar.
def rn [] {
    ^date "+%Y-%m-%d %H:%M:%S %Z"
    ^cal
}

# ── Git WIP workflow ─────────────────────────────────────────────────────────

# Create a quick WIP commit (no hooks).
def gwip [] {
    let added = (^git add -A | complete)
    if $added.exit_code != 0 {
        if ($added.stderr | is-not-empty) { print -e -n $added.stderr }
        error make {msg: "gwip: git add failed"}
    }
    ^git commit --no-verify -m '--wip-- [skip ci]'
}

# Undo the last WIP commit (soft reset).
def gunwip [] {
    let res = (^git log -1 --format=%s | complete)
    let subject = ($res.stdout | str trim)
    if (($res.exit_code == 0) and ($subject == '--wip-- [skip ci]')) {
        ^git reset HEAD~1
    } else {
        error make {msg: "gunwip: last commit is not a WIP commit"}
    }
}

# Delete local branches already merged into the default branch.
def gbda [] {
    let head = (^git symbolic-ref --quiet --short refs/remotes/origin/HEAD | complete)
    let head_name = ($head.stdout | str trim)
    let base = if (($head.exit_code == 0) and ($head_name | is-not-empty)) {
        $head_name | str replace --regex '^origin/' ''
    } else {
        "main"
    }

    let branches = (^git branch --merged $base | complete)
    if $branches.exit_code != 0 {
        if ($branches.stderr | is-not-empty) { print -e -n $branches.stderr }
        error make {msg: $"gbda: cannot list branches merged into ($base)"}
    }
    let merged = ($branches.stdout
        | lines
        | each {|l| $l | str trim }
        | where {|l| ($l | is-not-empty) and (not ($l | str starts-with "*")) and (not ($l | str starts-with "+")) and ($l != $base) })

    if ($merged | is-empty) {
        print "gbda: no merged branches to delete"
        return
    }
    ^git branch -d -- ...$merged
}

# ── Network ──────────────────────────────────────────────────────────────────

# Show listening TCP ports.
def ports [] {
    if (which lsof | is-not-empty) {
        let res = (^lsof -nP -iTCP -sTCP:LISTEN | complete)
        if ($res.stderr | is-not-empty) { print -e -n $res.stderr }
        $res.stdout
    } else if (which ss | is-not-empty) {
        let res = (^ss -ltnp | complete)
        if ($res.stderr | is-not-empty) { print -e -n $res.stderr }
        $res.stdout
    } else if (which netstat | is-not-empty) {
        let res = (^netstat -an | complete)
        let hits = ($res.stdout | lines | where {|l| $l | str contains "LISTEN" })
        $hits | str join (char nl)
    } else {
        error make {msg: "ports: no lsof, ss, or netstat found"}
    }
}

# Show the public IP address.
def myip [] {
    if (which curl | is-empty) {
        error make {msg: "myip: curl is required"}
    }
    let first = (^curl -fsS https://api.ipify.org | complete)
    let out = if $first.exit_code == 0 {
        $first.stdout
    } else {
        let second = (^curl -fsS https://ifconfig.me | complete)
        $second.stdout
    }
    $out | str trim
}

# ── Secure clipboard ─────────────────────────────────────────────────────────

# Copy to clipboard and auto-clear after N seconds (default: 30).
def clip-secure [text?: string, timeout?: any] {
    let value = if ($text | default "" | is-empty) {
        ($in | default "" | into string)
    } else {
        $text
    }
    let timeout_raw = ($timeout | default "" | into string)
    let wait = if ($timeout_raw | is-empty) { 30 } else { $timeout_raw | into int }

    clip $value
    print $"Copied to clipboard \(auto-clears in ($wait)s\)"

    # Auto-clear in the background, but only if the clipboard still holds our text.
    job spawn {
        sleep ($wait * 1sec)
        let current = (try { paste_clip } catch { "" })
        if $current == $value {
            try { "" | clip } catch { }
        }
    }
}
