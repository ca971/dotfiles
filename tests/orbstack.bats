#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/orbstack.bats
# @description Bats tests for the OrbStack configuration contract.
# @author      ca971
# @license     MIT
# @since       2026-12-28
# @see         docs/ORBSTACK-AUDIT.md, scripts/orbstack-config.sh
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "orbstack bin is ahead of the mise shims in the PATH candidates" {
  pathfile="$repo/definitions/path.toml"
  orb_line=$(grep -n '\.orbstack/bin' "$pathfile" | cut -d: -f1)
  mise_line=$(grep -n 'mise/shims' "$pathfile" | cut -d: -f1)
  [ -n "$orb_line" ]
  [ -n "$mise_line" ]
  [ "$orb_line" -lt "$mise_line" ]
}

@test "orbstack-config script applies the documented settings" {
  script="$repo/scripts/orbstack-config.sh"
  [ -x "$script" ]
  bash -n "$script"
  for setting in cpu memory_mib rosetta docker.set_context \
    docker.expose_ports_to_lan machines.expose_ports_to_lan \
    mount_hide_shared app.start_at_login data_allow_backup \
    power.pause_in_sleep network_bridge network.https ssh.expose_port \
    k8s.enable; do
    grep -Fq "\"$setting=" "$script"
  done
}

@test "orbstack audit document exists with its scorecard" {
  [ -f "$repo/docs/ORBSTACK-AUDIT.md" ]
  grep -Fq 'Weighted total' "$repo/docs/ORBSTACK-AUDIT.md"
  grep -Fq '9.6' "$repo/docs/ORBSTACK-AUDIT.md"
}
