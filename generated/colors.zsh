#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ============================================================================
# @file        generated/colors.zsh
# @description Auto-generated color definitions from ssot/colors.toml.
#              DO NOT EDIT MANUALLY — regenerate with: just generate-colors
# @repository  https://github.com/ca971/zsh-config.git
# @generated   2026-12-17T14:42:18Z
# @source      ssot/colors.toml
# @license     MIT
# ============================================================================

# ── Guard ────────────────────────────────────────────────────────────────────
[[ -n "${_ZSH_GENERATED_COLORS_LOADED:-}" ]] && return 0
readonly _ZSH_GENERATED_COLORS_LOADED=1

# ── ANSI ──

typeset -gA ZSH_COLORS_ANSI=(
  [black]="#1e1e2e"
  [blue]="#89b4fa"
  [bright_black]="#585b70"
  [bright_blue]="#89b4fa"
  [bright_cyan]="#94e2d5"
  [bright_green]="#a6e3a1"
  [bright_magenta]="#cba6f7"
  [bright_red]="#f38ba8"
  [bright_white]="#cdd6f4"
  [bright_yellow]="#f9e2af"
  [cyan]="#94e2d5"
  [green]="#a6e3a1"
  [magenta]="#cba6f7"
  [red]="#f38ba8"
  [white]="#cdd6f4"
  [yellow]="#f9e2af"
)

typeset -g COLOR_BLACK="#1e1e2e"
typeset -g COLOR_BLUE="#89b4fa"
typeset -g COLOR_BRIGHT_BLACK="#585b70"
typeset -g COLOR_BRIGHT_BLUE="#89b4fa"
typeset -g COLOR_BRIGHT_CYAN="#94e2d5"
typeset -g COLOR_BRIGHT_GREEN="#a6e3a1"
typeset -g COLOR_BRIGHT_MAGENTA="#cba6f7"
typeset -g COLOR_BRIGHT_RED="#f38ba8"
typeset -g COLOR_BRIGHT_WHITE="#cdd6f4"
typeset -g COLOR_BRIGHT_YELLOW="#f9e2af"
typeset -g COLOR_CYAN="#94e2d5"
typeset -g COLOR_GREEN="#a6e3a1"
typeset -g COLOR_MAGENTA="#cba6f7"
typeset -g COLOR_RED="#f38ba8"
typeset -g COLOR_WHITE="#cdd6f4"
typeset -g COLOR_YELLOW="#f9e2af"

# ── CATPPUCCIN_MOCHA ──

typeset -gA ZSH_COLORS_CATPPUCCIN_MOCHA=(
  [base]="#1e1e2e"
  [blue]="#89b4fa"
  [crust]="#11111b"
  [flamingo]="#f2cdcd"
  [green]="#a6e3a1"
  [lavender]="#b4befe"
  [mantle]="#181825"
  [maroon]="#eba0ac"
  [mauve]="#cba6f7"
  [overlay0]="#6c7086"
  [overlay1]="#7f849c"
  [overlay2]="#9399b2"
  [peach]="#fab387"
  [pink]="#f5c2e7"
  [red]="#f38ba8"
  [rosewater]="#f5e0dc"
  [sapphire]="#74c7ec"
  [sky]="#89dcfe"
  [subtext0]="#a6adc8"
  [subtext1]="#bac2de"
  [surface0]="#313244"
  [surface1]="#45475a"
  [surface2]="#585b70"
  [teal]="#94e2d5"
  [text]="#cdd6f4"
  [yellow]="#f9e2af"
)

# ── CATPPUCCIN_LATTE ──

typeset -gA ZSH_COLORS_CATPPUCCIN_LATTE=(
  [base]="#eff1f5"
  [blue]="#1e66f5"
  [crust]="#dce0e8"
  [flamingo]="#dd7878"
  [green]="#40a02b"
  [lavender]="#7287fd"
  [mantle]="#e6e9ef"
  [maroon]="#e64553"
  [mauve]="#8839ef"
  [overlay0]="#9ca0b0"
  [overlay1]="#8c8fa1"
  [overlay2]="#7c7f93"
  [peach]="#fe640b"
  [pink]="#ea76cb"
  [red]="#d20f39"
  [rosewater]="#dc8a78"
  [sapphire]="#209fb5"
  [sky]="#04a5e5"
  [subtext0]="#6c6f85"
  [subtext1]="#5c5f77"
  [surface0]="#ccd0da"
  [surface1]="#bcc0cc"
  [surface2]="#acb0be"
  [teal]="#179299"
  [text]="#4c4f69"
  [yellow]="#df8e1d"
)

# ── TOKYONIGHT ──

typeset -gA ZSH_COLORS_TOKYONIGHT=(
  [bg_dark]="#16161e"
  [bg_float]="#16161e"
  [bg_highlight]="#292e42"
  [bg_popup]="#16161e"
  [bg_search]="#3d59a1"
  [bg_sidebar]="#16161e"
  [bg_statusline]="#16161e"
  [bg_visual]="#283457"
  [bg]="#1a1b26"
  [blue]="#7aa2f7"
  [blue0]="#3d59a1"
  [blue1]="#2ac3de"
  [blue2]="#0db9d7"
  [blue5]="#89ddff"
  [blue6]="#b4f9f8"
  [blue7]="#394b70"
  [comment]="#565f89"
  [cyan]="#7dcfff"
  [dark3]="#545c7e"
  [dark5]="#737aa2"
  [fg_dark]="#a9b1d6"
  [fg_float]="#c0caf5"
  [fg_gutter]="#3b4261"
  [fg_sidebar]="#a9b1d6"
  [fg]="#c0caf5"
  [green]="#9ece6a"
  [green1]="#73daca"
  [green2]="#41a6b5"
  [magenta]="#bb9af7"
  [magenta2]="#ff007c"
  [orange]="#ff9e64"
  [purple]="#9d7cd8"
  [red]="#f7768e"
  [red1]="#db4b4b"
  [teal]="#1abc9c"
  [terminal_black]="#414868"
  [yellow]="#e0af68"
)

# ── SEMANTIC ──

typeset -gA ZSH_COLORS_SEMANTIC=(
  [accent]="#cba6f7"
  [background]="#1e1e2e"
  [border]="#45475a"
  [debug]="#94e2d5"
  [error]="#f38ba8"
  [foreground]="#cdd6f4"
  [info]="#89b4fa"
  [muted]="#6c7086"
  [success]="#a6e3a1"
  [surface]="#313244"
  [warning]="#f9e2af"
)

typeset -g COLOR_ACCENT="#cba6f7"
typeset -g COLOR_BACKGROUND="#1e1e2e"
typeset -g COLOR_BORDER="#45475a"
typeset -g COLOR_DEBUG="#94e2d5"
typeset -g COLOR_ERROR="#f38ba8"
typeset -g COLOR_FOREGROUND="#cdd6f4"
typeset -g COLOR_INFO="#89b4fa"
typeset -g COLOR_MUTED="#6c7086"
typeset -g COLOR_SUCCESS="#a6e3a1"
typeset -g COLOR_SURFACE="#313244"
typeset -g COLOR_WARNING="#f9e2af"

# ── LS_COLORS ──

typeset -gA ZSH_COLORS_LS_COLORS=(
  [archive]="#fab387"
  [broken_symlink]="#f38ba8"
  [directory]="#89b4fa"
  [document]="#f9e2af"
  [executable]="#a6e3a1"
  [media]="#cba6f7"
  [socket]="#f5c2e7"
  [symlink]="#94e2d5"
)

# ── ANSI Escape Code Helpers ─────────────────────────────────────────────────

typeset -g RESET=$'\033[0m'
typeset -g BOLD=$'\033[1m'
typeset -g DIM=$'\033[2m'
typeset -g ITALIC=$'\033[3m'
typeset -g UNDERLINE=$'\033[4m'

# ── Color Functions ──────────────────────────────────────────────────────────

function color_fg() {
  local hex="${1#\#}"
  local text="$2"
  local r=$((16#${hex:0:2})) g=$((16#${hex:2:2})) b=$((16#${hex:4:2}))
  printf '\033[38;2;%d;%d;%dm%s\033[0m' "$r" "$g" "$b" "$text"
}

function color_bg() {
  local hex="${1#\#}"
  local text="$2"
  local r=$((16#${hex:0:2})) g=$((16#${hex:2:2})) b=$((16#${hex:4:2}))
  printf '\033[48;2;%d;%d;%dm%s\033[0m' "$r" "$g" "$b" "$text"
}

function color_swatch() {
  printf "\n  🎨 Color Swatch\n"
  local section_var section_name
  for section_var in ${(k)parameters[(I)ZSH_COLORS_*]}; do
    section_name="${section_var#ZSH_COLORS_}"
    printf "\n  [%s]\n" "${section_name:l}"
    local -A colors=("${(@Pkv)section_var}")
    for name in "${(@ko)colors}"; do
      local hex="${colors[$name]}"
      color_fg "$hex" "  ██"
      printf " %-20s %s\n" "$name" "$hex"
    done
  done
  printf "\n"
}

# ── LS_COLORS ────────────────────────────────────────────────────────────────

export LS_COLORS="di=38;2;137;180;250:ln=38;2;148;226;213:ex=38;2;166;227;161:or=38;2;243;139;168;1:so=38;2;245;194;231:*.tar=38;2;250;179;135:*.gz=38;2;250;179;135:*.bz2=38;2;250;179;135:*.xz=38;2;250;179;135:*.zip=38;2;250;179;135:*.7z=38;2;250;179;135:*.rar=38;2;250;179;135:*.zst=38;2;250;179;135:*.lz4=38;2;250;179;135:*.lzma=38;2;250;179;135:*.tgz=38;2;250;179;135:*.tbz=38;2;250;179;135:*.txz=38;2;250;179;135:*.jpg=38;2;203;166;247:*.jpeg=38;2;203;166;247:*.png=38;2;203;166;247:*.gif=38;2;203;166;247:*.bmp=38;2;203;166;247:*.svg=38;2;203;166;247:*.webp=38;2;203;166;247:*.ico=38;2;203;166;247:*.mp3=38;2;203;166;247:*.flac=38;2;203;166;247:*.wav=38;2;203;166;247:*.ogg=38;2;203;166;247:*.mp4=38;2;203;166;247:*.mkv=38;2;203;166;247:*.avi=38;2;203;166;247:*.webm=38;2;203;166;247:*.mov=38;2;203;166;247:*.pdf=38;2;249;226;175:*.doc=38;2;249;226;175:*.docx=38;2;249;226;175:*.xls=38;2;249;226;175:*.xlsx=38;2;249;226;175:*.ppt=38;2;249;226;175:*.pptx=38;2;249;226;175:*.odt=38;2;249;226;175:*.ods=38;2;249;226;175:*.txt=38;2;249;226;175:*.md=38;2;249;226;175:*.rst=38;2;249;226;175:*.csv=38;2;249;226;175:"

# vim: ft=zsh ts=2 sw=2 et
