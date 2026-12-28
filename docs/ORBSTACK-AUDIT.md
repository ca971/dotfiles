<!--
@file        docs/ORBSTACK-AUDIT.md
@description OrbStack 2.2.5 configuration audit, scorecard and remediation record.
@author      ca971
@license     MIT
@since       2026-12-28
@see         home/dot_config/colima/colima.yaml, definitions/path.toml
-->

# OrbStack configuration audit

Audited on 2026-12-28 against **OrbStack 2.2.5 (21124)** on macOS, installed
from the Homebrew cask (`manifests/Brewfile`, pinned in
`manifests/versions.snapshot.txt`).

Evidence:

- `brew reinstall --cask orbstack` (2.2.5) and `orbctl start`;
- `orbctl doctor` → **all checks passed**, docker server reachable (29.8.2),
  context `orbstack`;
- `orbctl config show` — the settings below are the effective values;
- `scripts/orbstack-config.sh --check` → configuration matches (14 settings);
- `tests/orbstack.bats` passes.

## Scorecard

| Area | Weight | Score | Evidence |
| --- | ---: | ---: | --- |
| Correctness and validation | 20 | 9.8 | Reinstalled from the pinned cask; `orbctl doctor` passes; docker server 29.8.2; context `orbstack`. |
| Resource sizing | 15 | 9.5 | `cpu` = all cores (12), `memory_mib` = half the host RAM (9216 of 18432 MiB), matching the Colima profile. |
| Docker integration | 15 | 9.7 | `docker.set_context true`, `docker.node_name orbstack`, docker-compose and kubectl from OrbStack. |
| Network and security | 15 | 9.5 | `docker.expose_ports_to_lan false`, `machines.expose_ports_to_lan false`, `ssh.expose_port false`, `network.https true`, `network_bridge true`. |
| macOS integration | 10 | 9.5 | `app.start_at_login true`, `mount_hide_shared true`, `data_allow_backup false`, `power.pause_in_sleep true`. |
| PATH and CLI resolution | 10 | 9.5 | `$HOME/.orbstack/bin` is ahead of the mise shims in `definitions/path.toml`; `docker`/`kubectl` resolve to OrbStack. |
| Automation and documentation | 10 | 9.5 | `scripts/orbstack-config.sh` (idempotent, `--check`), `just orbstack-config`, this audit. |
| Tests | 5 | 9.5 | `tests/orbstack.bats` (path order, script contract, settings list). |
| **Weighted total** | **100** | **9.6** | |

## Settings applied (`scripts/orbstack-config.sh`)

| Key | Value | Why |
| --- | --- | --- |
| `cpu` | all cores (12) | CPU is a ceiling, not a reservation. |
| `memory_mib` | half the host RAM (9216) | Same split as the Colima profile (8 GiB of 18). |
| `rosetta` | `true` | Fast amd64 emulation on Apple Silicon. |
| `docker.set_context` | `true` | Docker CLI targets OrbStack without manual context switching. |
| `docker.expose_ports_to_lan` | `false` | Published ports stay on localhost (security). |
| `machines.expose_ports_to_lan` | `false` | Same for Linux machines. |
| `mount_hide_shared` | `true` | Keeps the OrbStack volume out of Finder/Desktop. |
| `app.start_at_login` | `true` | Containers are ready after a reboot. |
| `data_allow_backup` | `false` | VM data is not a backup candidate. |
| `power.pause_in_sleep` | `true` | No wake-ups while asleep. |
| `network_bridge` | `true` | Direct access to container/machine IPs. |
| `network.https` | `true` | OrbStack HTTPS domains for local services. |
| `ssh.expose_port` | `false` | SSH server not exposed to the LAN. |
| `k8s.enable` | `false` | Kubernetes is opt-in (same as the Colima profile). |

## Verification

```sh
bash scripts/orbstack-config.sh --check
orbctl doctor
docker version --format '{{.Server.Version}}'
```

## Residual trade-offs

- `~/.orbstack/bin` must come before the mise shims — done in
  `definitions/path.toml`; the doctor still lists the mise docker/kubectl
  shims as secondary PATH entries (harmless).
- Kubernetes is disabled by default: enable it with
  `orbctl config set k8s.enable true` when needed.
- The OrbStack settings are not a file (they live in OrbStack's own store),
  so they are applied through `orbctl config set` by the script rather than
  by chezmoi (unlike `colima.yaml`).
