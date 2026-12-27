# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/helpers-system.nu
# @description Nushell port of the system helpers (functions/system.zsh and
#              home/dot_config/fish/functions/*.fish): process management,
#              system overview, PATH audits, cache cleanup and env summary.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/system.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

# ── Process management ──────────────────────────────────────────────────────

# Find processes by name (case-insensitive).
def psfind [pattern?: any] {
    let pattern = ($pattern | default "" | into string)
    if ($pattern | is-empty) {
        error make {msg: "usage: psfind <pattern>"}
    }
    ^ps aux | ^head -n 1
    let res = (^ps aux | ^grep -iv grep | ^grep -i -- $pattern | complete)
    if ($res.stdout | is-not-empty) { print -n $res.stdout }
}

# Kill processes by name (with confirmation).
def pskill [pattern?: any, signal?: any] {
    let pattern = ($pattern | default "" | into string)
    let signal_raw = ($signal | default "" | into string)
    if ($pattern | is-empty) {
        error make {msg: "usage: pskill <pattern> [signal]"}
    }
    let signal = if ($signal_raw | is-empty) { "15" } else { $signal_raw }

    let pg = (^pgrep -if -- $pattern | complete)
    let pids = ($pg.stdout | lines | where {|l| $l | is-not-empty })
    if ($pids | is-empty) {
        print $"No processes matching: ($pattern)"
        return
    }

    print $"  Processes matching '($pattern)':"
    print ""
    let ps_res = (^ps -p ($pids | str join ",") -o pid,user,%cpu,%mem,comm | complete)
    if ($ps_res.stdout | is-not-empty) { print -n $ps_res.stdout }

    if (confirm $"\nKill these processes \(signal ($signal)\)?") {
        ^kill $"-($signal)" ...$pids
        print $"Sent signal ($signal) to matching processes"
    }
}

# Show the top resource-consuming processes.
def procs [sort_by?: any, count?: any] {
    let sort_arg = ($sort_by | default "" | into string)
    let sort_by = if ($sort_arg | is-empty) { "cpu" } else { $sort_arg }
    let count_arg = ($count | default "" | into string)
    let count = if ($count_arg | is-empty) { 15 } else { $count_arg | into int }

    if $sort_by == "cpu" {
        print ""
        print $"  🔥 Top ($count) Processes by CPU"
        print ""
        if $nu.os-info.name == "macos" {
            ^ps aux -r | ^head -n ($count + 1)
        } else {
            ^ps aux --sort=-%cpu | ^head -n ($count + 1)
        }
    } else if $sort_by == "mem" {
        print ""
        print $"  💾 Top ($count) Processes by Memory"
        print ""
        if $nu.os-info.name == "macos" {
            ^ps aux -m | ^head -n ($count + 1)
        } else {
            ^ps aux --sort=-%mem | ^head -n ($count + 1)
        }
    } else {
        error make {msg: "Sort by 'cpu' or 'mem'"}
    }
    print ""
}

# ── System information ──────────────────────────────────────────────────────

# Show a comprehensive system overview.
def overview [] {
    print ""
    print "  🖥  System Overview"
    print "  ═══════════════════════════════════"
    print ""

    print "  ── OS & Kernel ──"
    if (which fastfetch | is-not-empty) {
        let res = (^fastfetch --structure OS:Kernel:Uptime --logo none | complete)
        if ($res.stdout | is-not-empty) { print -n $res.stdout }
        if ($res.stderr | is-not-empty) { print -e -n $res.stderr }
    } else {
        let os = ((^uname -srm | complete).stdout | str trim)
        print $"  OS:      ($os)"
        let up_p = (^uptime -p | complete)
        let uptime_str = if (($up_p.exit_code == 0) and (($up_p.stdout | str trim) | is-not-empty)) {
            $up_p.stdout | str trim
        } else {
            let raw = ((^uptime | complete).stdout | str trim)
            if ($raw | is-empty) {
                "N/A"
            } else {
                let after = ($raw | split row "up " | last)
                let parts = ($after | split row "," | take 2 | each {|p| $p | str trim })
                $parts | str join " "
            }
        }
        print $"  Uptime:  ($uptime_str)"
    }

    let uname_s = ((^uname -s | complete).stdout | str trim | str lowercase)
    let platform = if ($uname_s | str starts-with "darwin") {
        "darwin"
    } else if ($uname_s | str starts-with "linux") {
        let pv = if ("/proc/version" | path exists) { open --raw "/proc/version" | str lowercase } else { "" }
        if (($pv | str contains "microsoft") or ($pv | str contains "wsl")) { "wsl" } else { "linux" }
    } else if ($uname_s | str starts-with "freebsd") {
        "freebsd"
    } else if ($uname_s | str starts-with "openbsd") {
        "openbsd"
    } else if ($uname_s | str starts-with "netbsd") {
        "netbsd"
    } else {
        "unknown"
    }

    let distro = if $platform == "darwin" {
        "macos"
    } else if ($platform in ["freebsd" "openbsd" "netbsd"]) {
        $platform
    } else if ($platform in ["linux" "wsl"]) {
        if ("/etc/os-release" | path exists) {
            let lines = (open --raw "/etc/os-release" | lines)
            let id_lines = ($lines | where {|l| $l | str starts-with "ID=" })
            if ($id_lines | is-empty) {
                "unknown"
            } else {
                let value = ($id_lines | first | str replace "ID=" "" | str replace -a '"' '' | str trim | str lowercase)
                if ($value | is-empty) { "unknown" } else { $value }
            }
        } else if (which lsb_release | is-not-empty) {
            let v = ((^lsb_release -si | complete).stdout | str trim | str lowercase)
            if ($v | is-empty) { "unknown" } else { $v }
        } else if ("/etc/arch-release" | path exists) {
            "arch"
        } else if ("/etc/debian_version" | path exists) {
            "debian"
        } else if ("/etc/fedora-release" | path exists) {
            "fedora"
        } else if ("/etc/redhat-release" | path exists) {
            "rhel"
        } else {
            "unknown"
        }
    } else {
        "unknown"
    }

    let term_program = ($env | get -o TERM_PROGRAM | default "")
    let term = ($env | get -o TERM | default "")
    let terminal = if ($env | get -o GHOSTTY_RESOURCES_DIR | is-not-empty) {
        "ghostty"
    } else if (($env | get -o WEZTERM_EXECUTABLE | is-not-empty) or $term_program == "WezTerm") {
        "wezterm"
    } else if (($term == "xterm-kitty") or ($env | get -o KITTY_PID | is-not-empty)) {
        "kitty"
    } else if ($term_program == "iTerm.app") {
        "iterm"
    } else if (($env | get -o ALACRITTY_SOCKET | is-not-empty) or $term_program == "Alacritty") {
        "alacritty"
    } else if ($term_program == "Apple_Terminal") {
        "apple-terminal"
    } else if (($term_program == "vscode") or ($env | get -o VSCODE_INJECTION | is-not-empty)) {
        "vscode"
    } else if ($env | get -o WT_SESSION | is-not-empty) {
        "windows-terminal"
    } else if (($term_program == "tmux") or ($env | get -o TMUX | is-not-empty)) {
        "tmux"
    } else if ($term_program | is-not-empty) {
        $term_program | str lowercase
    } else {
        "unknown"
    }

    let shell_path = ($env | get -o SHELL | default "")
    let shell_name = if ($shell_path | is-empty) { "nu" } else { $shell_path | path basename }
    let nu_version = ($env | get -o NU_VERSION | default "")

    print ""
    print "  ── Shell & Terminal ──"
    print $"  Shell:     ($shell_name) \(($nu_version)\)"
    print $"  Terminal:  ($terminal)"
    print $"  Platform:  ($platform) \(($distro)\)"

    if ((which btop | is-not-empty) or (which top | is-not-empty)) {
        print ""
        print "  ── Resources ──"
        if $platform == "darwin" {
            let cores = ((^sysctl -n hw.ncpu | complete).stdout | str trim)
            let mem_bytes = ((^sysctl -n hw.memsize | complete).stdout | str trim | into int)
            let mem_gb = ($mem_bytes // 1073741824)
            print $"  CPU:     ($cores) cores"
            print $"  Memory:  ($mem_gb) GB"
        } else {
            let cores = if (which nproc | is-not-empty) {
                ((^nproc | complete).stdout | str trim)
            } else {
                "N/A"
            }
            print $"  CPU:     ($cores) cores"
            if (which free | is-not-empty) {
                let mem = ((^free -h | complete).stdout | ^awk '/^Mem:/{print $3 "/" $2}' | complete).stdout | str trim
                print $"  Memory:  ($mem)"
            }
        }
    }

    print ""
    print "  ═══════════════════════════════════"
    print ""
}

# ── PATH management ─────────────────────────────────────────────────────────

# Compatibility wrapper for the shared pathshow command.
def path_audit [...args: any] {
    if (which pathshow | is-empty) {
        error make {msg: "path_audit: pathshow is not installed."}
    }
    let res = (^pathshow ...$args | complete)
    if ($res.stdout | is-not-empty) { print -n $res.stdout }
    if ($res.stderr | is-not-empty) { print -e -n $res.stderr }
}

# Compatibility wrapper for the shared PATH audit.
def path_dupes [...args: any] {
    if (which pathshow | is-empty) {
        error make {msg: "path_dupes: pathshow is not installed."}
    }
    let res = (^pathshow --check ...$args | complete)
    if ($res.stdout | is-not-empty) { print -n $res.stdout }
    if ($res.stderr | is-not-empty) { print -e -n $res.stderr }
}

# ── Cleanup & maintenance ───────────────────────────────────────────────────

# Clean common cache directories to free disk space.
def cache_clean [] {
    print ""
    print "  🧹 Cache Cleanup"
    print ""

    let home = ($env | get -o HOME | default "")
    let xdg_raw = ($env | get -o XDG_CACHE_HOME | default "")
    let xdg_cache = if ($xdg_raw | is-empty) { $home | path join ".cache" } else { $xdg_raw }
    let zsh_raw = ($env | get -o ZSH_CACHE_DIR | default "")
    let zsh_cache = if ($zsh_raw | is-empty) { $xdg_cache | path join "zsh" } else { $zsh_raw }
    let cargo_raw = ($env | get -o CARGO_HOME | default "")
    let cargo_home = if ($cargo_raw | is-empty) { $home | path join ".cargo" } else { $cargo_raw }
    let go_raw = ($env | get -o GOMODCACHE | default "")
    let go_modcache = if ($go_raw | is-empty) { $xdg_cache | path join "go" "mod" } else { $go_raw }
    let mise_raw = ($env | get -o MISE_CACHE_DIR | default "")
    let mise_cache = if ($mise_raw | is-empty) { $xdg_cache | path join "mise" } else { $mise_raw }

    let caches = [
        {name: "ZSH", path: $zsh_cache}
        {name: "pip", path: ($xdg_cache | path join "pip")}
        {name: "npm", path: ($xdg_cache | path join "npm")}
        {name: "cargo", path: ($cargo_home | path join "registry")}
        {name: "go", path: $go_modcache}
        {name: "mise", path: $mise_cache}
    ]

    for c in $caches {
        if (^test -d $c.path | complete).exit_code == 0 {
            let size = ((^du -sh $c.path | complete).stdout | str trim | split row (char tab) | first)
            let label = ($c.name | fill -w 12)
            let size_label = ($size | fill -w 8 -a r)
            print $"  ($label) ($size_label)  ($c.path)"
        }
    }

    if (confirm "\nClean these caches?") {
        for c in $caches {
            if (^test -d $c.path | complete).exit_code == 0 {
                let entries = (try { ls -a $c.path | get name } catch { [] })
                let entries = ($entries | where {|p| not (($p | path basename) | str starts-with ".") })
                if ($entries | is-not-empty) {
                    ^rm -rf ...$entries | complete | ignore
                }
                print $"  ✅ Cleaned: ($c.name)"
            }
        }
    }
    print ""
}

# Show shell startup environment summary (for debugging).
def env_summary [] {
    let config_dir = ($nu.default-config-dir | into string)
    let editor = ($env | get -o EDITOR | default "")
    let pager = ($env | get -o PAGER | default "")
    let shell = ($env | get -o SHELL | default "")
    let term = ($env | get -o TERM | default "")
    let lang = ($env | get -o LANG | default "")
    let home = ($env | get -o HOME | default "")
    let user = ($env | get -o USER | default "")

    mut pkg_mgr = "unknown"
    for candidate in [brew nix-env pacman apt dnf zypper apk xbps-install pkg pkg_add pkgin] {
        if (which $candidate | is-not-empty) {
            $pkg_mgr = $candidate
            break
        }
    }

    print ""
    print "  🔧 Environment Summary"
    print "  ─────────────────────────────────"
    print $"  NU_CFG:    ($config_dir)"
    print $"  EDITOR:    ($editor)"
    print $"  PAGER:     ($pager)"
    print $"  SHELL:     ($shell)"
    print $"  TERM:      ($term)"
    print $"  LANG:      ($lang)"
    print $"  HOME:      ($home)"
    print $"  USER:      ($user)"
    print $"  PKG_MGR:   ($pkg_mgr)"
    print "  ─────────────────────────────────"
    print ""
}
