#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/tmux.bats
# @description Bats tests for tmux layouts, bindings, and state isolation.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
  export LC_ALL=C.UTF-8
  sock="dotfiles-v3-test-$$"
  tmux -L "$sock" -f /dev/null new-session -d -s test -x 120 -y 30
  tmux -L "$sock" source-file "$HOME/.config/tmux/conf.d/00-core.conf"
  tmux -L "$sock" source-file "$HOME/.config/tmux/conf.d/10-keys.conf"
}

teardown() {
  tmux -L "${sock:-}" kill-server 2>/dev/null || true
  tmux -L "${sock2:-}" kill-server 2>/dev/null || true
  teardown_dotfiles
}

@test "tmux layout defaults are percentage-based" {
  run tmux -L "$sock" show-window-options -gv main-pane-width
  [ "$status" -eq 0 ]
  [ "$output" = "60%" ]

  run tmux -L "$sock" show-window-options -gv main-pane-height
  [ "$status" -eq 0 ]
  [ "$output" = "60%" ]
}

@test "tmux layout bindings use the percentage options" {
  keys=$(tmux -L "$sock" list-keys -T root)
  [[ "$keys" == *'M-3'*'main-pane-height "60%"'* ]]
  [[ "$keys" == *'M-4'*'main-pane-width "60%"'* ]]
  [[ "$keys" == *'M-8'*'main-pane-width "70%"'* ]]
}

@test "tmux history uses XDG state and tpm config is deployed" {
  history=$(tmux -L "$sock" show-options -gv history-file)
  [[ "$history" == *'/.local/state/tmux/tmux-command-history'* ]]
  [ -f "$HOME/.config/tpm/tpm.yaml" ]
  grep -Fq 'tmux-resurrect' "$HOME/.config/tpm/tpm.yaml"
  [ -f "$HOME/.config/tmux/tmux.conf" ]
}

@test "tmux zoom badge is a magnifier driven by window_zoomed_flag" {
  tmux -L "$sock" source-file "$HOME/.config/tmux/conf.d/20-theme.conf"
  run tmux -L "$sock" show-window-options -gv window-status-format
  [ "$status" -eq 0 ]
  [[ "$output" == *"󰍉"* ]]
  [[ "$output" != *"⤢"* ]]
  [[ "$output" == *"window_zoomed_flag"* ]]

  run tmux -L "$sock" show-window-options -gv window-status-current-format
  [ "$status" -eq 0 ]
  [[ "$output" == *"󰍉"* ]]
  [[ "$output" == *"window_zoomed_flag"* ]]
}

@test "tmux startup restore returns the client to the launch directory" {
  script="$HOME/.config/tmux/scripts/startup-restore-run.sh"
  grep -Fq 'initial_cwd' "$script"
  grep -Fq 'initial_session' "$script"
  grep -Fq 'switch-client -t' "$script"
  grep -Fq 'new-session -d -s "$name" -c "$initial_cwd"' "$script"
}

@test "tmux full configuration loads in a private server" {
  sock2="dotfiles-v3-full-$$"
  run env HOME="$HOME" tmux -L "$sock2" -f "$HOME/.config/tmux/tmux.conf" new-session -d -s full -x 120 -y 30
  [ "$status" -eq 0 ]

  run tmux -L "$sock2" show-options -gv prefix
  [ "$status" -eq 0 ]
  [ "$output" = "C-Space" ]

  run tmux -L "$sock2" show-options -sv escape-time
  [ "$output" = "10" ]

  run tmux -L "$sock2" show-options -sv set-clipboard
  [ "$output" = "on" ]
}
