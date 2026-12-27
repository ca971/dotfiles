# @file        home/dot_config/fish/functions/overview.fish
# @description Show a comprehensive system overview.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function overview --description 'Show a comprehensive system overview'
    printf '\n  🖥  System Overview\n'
    printf '  ═══════════════════════════════════\n\n'

    printf '  ── OS & Kernel ──\n'
    if type -q fastfetch
        command fastfetch --structure OS:Kernel:Uptime --logo none 2>/dev/null
    else
        printf '  OS:      %s\n' (command uname -srm)
        set -l uptime_str (command uptime -p 2>/dev/null)
        if test -z "$uptime_str"
            set uptime_str (command uptime | command awk -F'up ' '{print $2}' | command awk -F',' '{print $1,$2}')
        end
        printf '  Uptime:  %s\n' "$uptime_str"
    end

    set -l kernel (string lower -- (command uname -s))
    set -l platform unknown
    switch $kernel
        case 'darwin*'
            set platform darwin
        case 'linux*'
            set platform linux
            if test -r /proc/version; and command grep -qi 'microsoft\|wsl' /proc/version 2>/dev/null
                set platform wsl
            end
        case 'freebsd*'
            set platform freebsd
        case 'openbsd*'
            set platform openbsd
        case 'netbsd*'
            set platform netbsd
    end

    set -l distro unknown
    switch $platform
        case darwin
            set distro macos
        case freebsd openbsd netbsd
            set distro $platform
        case linux wsl
            if test -r /etc/os-release
                set distro (string lower -- (command awk -F= '/^ID=/{gsub(/"/, "", $2); print $2; exit}' /etc/os-release))
            else if type -q lsb_release
                set distro (string lower -- (command lsb_release -si 2>/dev/null))
            else if test -f /etc/arch-release
                set distro arch
            else if test -f /etc/debian_version
                set distro debian
            else if test -f /etc/fedora-release
                set distro fedora
            else if test -f /etc/redhat-release
                set distro rhel
            end
            test -n "$distro"; or set distro unknown
    end

    set -l terminal unknown
    if set -q GHOSTTY_RESOURCES_DIR
        set terminal ghostty
    else if set -q WEZTERM_EXECUTABLE; or test "$TERM_PROGRAM" = WezTerm
        set terminal wezterm
    else if test "$TERM" = xterm-kitty; or set -q KITTY_PID
        set terminal kitty
    else if test "$TERM_PROGRAM" = iTerm.app
        set terminal iterm
    else if set -q ALACRITTY_SOCKET; or test "$TERM_PROGRAM" = Alacritty
        set terminal alacritty
    else if test "$TERM_PROGRAM" = Apple_Terminal
        set terminal apple-terminal
    else if test "$TERM_PROGRAM" = vscode; or set -q VSCODE_INJECTION
        set terminal vscode
    else if set -q WT_SESSION
        set terminal windows-terminal
    else if test "$TERM_PROGRAM" = tmux; or set -q TMUX
        set terminal tmux
    else if test -n "$TERM_PROGRAM"
        set terminal (string lower -- $TERM_PROGRAM)
    end

    printf '\n  ── Shell & Terminal ──\n'
    printf '  Shell:     %s (%s)\n' (command basename -- "$SHELL") "$FISH_VERSION"
    printf '  Terminal:  %s\n' "$terminal"
    printf '  Platform:  %s (%s)\n' "$platform" "$distro"

    if type -q btop; or type -q top
        printf '\n  ── Resources ──\n'
        if test "$platform" = darwin
            printf '  CPU:     %s cores\n' (command sysctl -n hw.ncpu)
            printf '  Memory:  %s GB\n' (math (command sysctl -n hw.memsize) / 1073741824)
        else
            set -l cores (command nproc 2>/dev/null)
            test -z "$cores"; and set cores N/A
            printf '  CPU:     %s cores\n' "$cores"
            printf '  Memory:  %s\n' (command free -h 2>/dev/null | command awk '/^Mem:/{print $3 "/" $2}')
        end
    end

    printf '\n  ═══════════════════════════════════\n\n'
end
