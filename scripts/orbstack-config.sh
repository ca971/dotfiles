#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/orbstack-config.sh
# @description Apply the documented OrbStack (macOS container runtime)
#              settings through orbctl. Idempotent; --check only verifies
#              that the current configuration matches.
# @author      ca971
# @license     MIT
# @since       2026-12-28
# @see         docs/ORBSTACK-AUDIT.md, definitions/path.toml
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: orbstack-config.sh [--check] [-h|--help]

Apply the dotfiles OrbStack settings (orbctl config set) or verify them.

  --check   Compare the current orbctl configuration with the expected
            values and exit 1 on a mismatch.
  -h, --help

Environment overrides: ORBSTACK_CPU (default: all cores),
ORBSTACK_MEMORY_MIB (default: half of the host memory).
USAGE
}

check_only=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --check) check_only=1 ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf 'orbstack-config: unknown argument: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

if [ "$(uname -s 2>/dev/null)" != "Darwin" ]; then
  printf 'orbstack-config: OrbStack is macOS-only; nothing to do on %s\n' "$(uname -s)" >&2
  exit 0
fi

command -v orbctl >/dev/null 2>&1 || {
  printf 'orbstack-config: orbctl not found (install the orbstack cask)\n' >&2
  exit 1
}

# Resource limits: all cores for CPU (it is a ceiling, not a reservation) and
# half of the host memory, matching the Colima profile (memory 8 GiB of 18).
cpu="${ORBSTACK_CPU:-$(sysctl -n hw.ncpu 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)}"
memory_mib="${ORBSTACK_MEMORY_MIB:-$(($(sysctl -n hw.memsize 2>/dev/null || echo 17179869184) / 2 / 1024 / 1024))}"

# The documented power-user profile (docs/ORBSTACK-AUDIT.md).
settings=(
  "cpu=$cpu"
  "memory_mib=$memory_mib"
  "rosetta=true"
  "docker.set_context=true"
  "docker.expose_ports_to_lan=false"
  "machines.expose_ports_to_lan=false"
  "mount_hide_shared=true"
  "app.start_at_login=true"
  "data_allow_backup=false"
  "power.pause_in_sleep=true"
  "network_bridge=true"
  "network.https=true"
  "ssh.expose_port=false"
  "k8s.enable=false"
)

if [ "$check_only" -eq 1 ]; then
  current="$(orbctl config show 2>/dev/null || true)"
  [ -n "$current" ] || {
    printf 'orbstack-config: could not read the OrbStack configuration\n' >&2
    exit 1
  }
  bad=0
  for item in "${settings[@]}"; do
    key="${item%%=*}"
    want="${item#*=}"
    got="$(printf '%s\n' "$current" | awk -F': ' -v k="$key" '$1 == k { print $2; exit }')"
    if [ "$got" != "$want" ]; then
      printf 'orbstack-config: %s is %s, expected %s\n' "$key" "${got:-<unset>}" "$want" >&2
      bad=1
    fi
  done
  if [ "$bad" -ne 0 ]; then
    printf 'orbstack-config: configuration differs; run: bash scripts/orbstack-config.sh\n' >&2
    exit 1
  fi
  printf 'orbstack-config: configuration matches (%d settings)\n' "${#settings[@]}"
  exit 0
fi

for item in "${settings[@]}"; do
  key="${item%%=*}"
  value="${item#*=}"
  orbctl config set "$key" "$value" >/dev/null
done

printf 'orbstack-config: applied %d settings (cpu=%s, memory_mib=%s)\n' \
  "${#settings[@]}" "$cpu" "$memory_mib"
printf 'orbstack-config: restart OrbStack to apply: orbctl stop && orbctl start\n'
