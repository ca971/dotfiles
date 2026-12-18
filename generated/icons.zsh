#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ============================================================================
# @file        generated/icons.zsh
# @description Auto-generated Nerd Font icon definitions from ssot/icons.toml.
#              DO NOT EDIT MANUALLY — regenerate with: just generate-icons
# @generated   2026-12-17T14:42:21Z
# @license     MIT
# ============================================================================

[[ -n "${_ZSH_GENERATED_ICONS_LOADED:-}" ]] && return 0
readonly _ZSH_GENERATED_ICONS_LOADED=1

typeset -gi ZSH_ICONS_ENABLED=${ZSH_ICONS_ENABLED:-1}

typeset -gA ZSH_ICONS=(
  # ── status ──
  [status.debug]=""
  [status.error]="✗"
  [status.flame]=""
  [status.info]=""
  [status.lightning]=""
  [status.loading]="󰔟"
  [status.locked]=""
  [status.pending]=""
  [status.question]=""
  [status.rocket]=""
  [status.star]=""
  [status.success]="✓"
  [status.unlocked]=""
  [status.warning]=""
  # ── arrows ──
  [arrows.branch]=""
  [arrows.chevron_right]=""
  [arrows.down]=""
  [arrows.forward]="󰒈"
  [arrows.left]=""
  [arrows.right]=""
  [arrows.separator_thin]=""
  [arrows.separator]=""
  [arrows.up]=""
  # ── files ──
  [files.archive]=""
  [files.binary]=""
  [files.code]=""
  [files.config]=""
  [files.database]=""
  [files.document]="󰈙"
  [files.file]=""
  [files.folder_open]=""
  [files.folder]=""
  [files.hidden]="󰘓"
  [files.image]=""
  [files.lockfile]="󰌾"
  [files.symlink]=""
  [files.terminal]=""
  # ── dev ──
  [dev.api]="󰒎"
  [dev.bug]=""
  [dev.cloud]=""
  [dev.db]=""
  [dev.docker]=""
  [dev.git_branch]=""
  [dev.git_commit]=""
  [dev.git_merge]=""
  [dev.git_pr]=""
  [dev.github]=""
  [dev.kubernetes]="☸"
  [dev.package]=""
  [dev.pipeline]="󰕃"
  [dev.server]=""
  [dev.test]=""
  # ── languages ──
  [languages.angular]=""
  [languages.bun]=""
  [languages.c]=""
  [languages.cpp]=""
  [languages.csharp]="󰌛"
  [languages.css]=""
  [languages.deno]=""
  [languages.go]=""
  [languages.html]=""
  [languages.java]=""
  [languages.javascript]=""
  [languages.kotlin]=""
  [languages.lua]=""
  [languages.node]=""
  [languages.php]=""
  [languages.python]=""
  [languages.react]=""
  [languages.ruby]=""
  [languages.rust]=""
  [languages.svelte]=""
  [languages.swift]=""
  [languages.typescript]=""
  [languages.vim]=""
  [languages.vue]="󰡄"
  # ── system ──
  [system.battery]=""
  [system.bluetooth]=""
  [system.calendar]=""
  [system.clock]=""
  [system.cpu]=""
  [system.disk]=""
  [system.home]=""
  [system.linux]=""
  [system.macos]=""
  [system.memory]=""
  [system.network]="󰖩"
  [system.power]=""
  [system.search]=""
  [system.settings]=""
  [system.shield]="󰒃"
  [system.ssh]="󰣀"
  [system.temperature]=""
  [system.user]=""
  [system.windows]=""
  # ── tools ──
  [tools.ansible]="󱂚"
  [tools.aws]=""
  [tools.azure]="󰠅"
  [tools.cargo]="󰏗"
  [tools.docker]=""
  [tools.gcp]="󱇶"
  [tools.git]=""
  [tools.homebrew]=""
  [tools.kubernetes]="☸"
  [tools.neovim]=""
  [tools.nix]=""
  [tools.npm]=""
  [tools.pip]="󰏗"
  [tools.pnpm]="󰨋"
  [tools.terraform]="󱁢"
  [tools.yarn]=""
)

typeset -gA ZSH_ICONS_STATUS=(
  [debug]=""
  [error]="✗"
  [flame]=""
  [info]=""
  [lightning]=""
  [loading]="󰔟"
  [locked]=""
  [pending]=""
  [question]=""
  [rocket]=""
  [star]=""
  [success]="✓"
  [unlocked]=""
  [warning]=""
)

typeset -gA ZSH_ICONS_ARROWS=(
  [branch]=""
  [chevron_right]=""
  [down]=""
  [forward]="󰒈"
  [left]=""
  [right]=""
  [separator_thin]=""
  [separator]=""
  [up]=""
)

typeset -gA ZSH_ICONS_FILES=(
  [archive]=""
  [binary]=""
  [code]=""
  [config]=""
  [database]=""
  [document]="󰈙"
  [file]=""
  [folder_open]=""
  [folder]=""
  [hidden]="󰘓"
  [image]=""
  [lockfile]="󰌾"
  [symlink]=""
  [terminal]=""
)

typeset -gA ZSH_ICONS_DEV=(
  [api]="󰒎"
  [bug]=""
  [cloud]=""
  [db]=""
  [docker]=""
  [git_branch]=""
  [git_commit]=""
  [git_merge]=""
  [git_pr]=""
  [github]=""
  [kubernetes]="☸"
  [package]=""
  [pipeline]="󰕃"
  [server]=""
  [test]=""
)

typeset -gA ZSH_ICONS_LANGUAGES=(
  [angular]=""
  [bun]=""
  [c]=""
  [cpp]=""
  [csharp]="󰌛"
  [css]=""
  [deno]=""
  [go]=""
  [html]=""
  [java]=""
  [javascript]=""
  [kotlin]=""
  [lua]=""
  [node]=""
  [php]=""
  [python]=""
  [react]=""
  [ruby]=""
  [rust]=""
  [svelte]=""
  [swift]=""
  [typescript]=""
  [vim]=""
  [vue]="󰡄"
)

typeset -gA ZSH_ICONS_SYSTEM=(
  [battery]=""
  [bluetooth]=""
  [calendar]=""
  [clock]=""
  [cpu]=""
  [disk]=""
  [home]=""
  [linux]=""
  [macos]=""
  [memory]=""
  [network]="󰖩"
  [power]=""
  [search]=""
  [settings]=""
  [shield]="󰒃"
  [ssh]="󰣀"
  [temperature]=""
  [user]=""
  [windows]=""
)

typeset -gA ZSH_ICONS_TOOLS=(
  [ansible]="󱂚"
  [aws]=""
  [azure]="󰠅"
  [cargo]="󰏗"
  [docker]=""
  [gcp]="󱇶"
  [git]=""
  [homebrew]=""
  [kubernetes]="☸"
  [neovim]=""
  [nix]=""
  [npm]=""
  [pip]="󰏗"
  [pnpm]="󰨋"
  [terraform]="󱁢"
  [yarn]=""
)

if (( ZSH_ICONS_ENABLED )); then
  typeset -g ICON_SUCCESS="${ZSH_ICONS[status.success]:-✓}"
  typeset -g ICON_ERROR="${ZSH_ICONS[status.error]:-✗}"
  typeset -g ICON_WARNING="${ZSH_ICONS[status.warning]:-!}"
  typeset -g ICON_INFO="${ZSH_ICONS[status.info]:-i}"
  typeset -g ICON_FOLDER="${ZSH_ICONS[files.folder]:-/}"
  typeset -g ICON_FILE="${ZSH_ICONS[files.file]:--}"
  typeset -g ICON_GIT="${ZSH_ICONS[dev.git_branch]:-Y}"
  typeset -g ICON_DOCKER="${ZSH_ICONS[dev.docker]:-D}"
else
  typeset -g ICON_SUCCESS="+"
  typeset -g ICON_ERROR="x"
  typeset -g ICON_WARNING="!"
  typeset -g ICON_INFO="i"
  typeset -g ICON_FOLDER="/"
  typeset -g ICON_FILE="-"
  typeset -g ICON_GIT="Y"
  typeset -g ICON_DOCKER="D"
fi

function icon() {
  if (( ZSH_ICONS_ENABLED )); then
    printf '%s' "${ZSH_ICONS[$1]:-${2:-?}}"
  else
    printf '%s' "${2:-}"
  fi
}

function icon_preview() {
  printf "\n  🔣 Icon Preview (%d icons)\n\n" "${#ZSH_ICONS}"
  for key in "${(@ko)ZSH_ICONS}"; do
    printf "  %s  %s\n" "${ZSH_ICONS[$key]}" "$key"
  done
  printf "\n"
}

# vim: ft=zsh ts=2 sw=2 et
