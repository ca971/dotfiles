<!--
@file        home/dot_config/mise/README.md
@description Guide to the global mise configuration layout and generated
              files.
@author      ca971
@license     MIT
@since       2026-12-17
@see         home/dot_config/mise/config.toml
-->

# mise global configuration

This directory is managed by chezmoi and deployed to `~/.config/mise`. It is
the single source of truth for the global workstation toolchain.

## Layout

| Path                              | Purpose                                                          |
| --------------------------------- | ---------------------------------------------------------------- |
| `config.toml`                     | Global settings, backend aliases and global write routing.      |
| `conf.d/10-profile.toml`          | Generated `disable_tools` list for the active machine profile.   |
| `conf.d/20-tools.toml`            | Tool requests. Target of `mise use --global`.                    |
| `conf.d/30-task-templates.toml`   | Reusable task templates for project and global tasks.            |
| `miserc.toml`                     | Early settings read before config discovery (ignored paths).     |
| `tasks/`                          | Global executable file tasks (`format-all`, `lint-all`, …).      |
| `mise.lock`                       | Resolved versions, download URLs and checksums for this machine. |
| `locks/`                          | Dependency graphs for pipx/pypi-backed tools.                    |

`mise.toml` intentionally does **not** exist here: a global `mise.toml` takes
precedence over `config.toml`, which would defeat `conf.d` fragments and
`mise settings set` (which writes `config.toml`).

## Everyday commands

```sh
mise install                 # install everything this configuration requests
mise install --locked        # exact rebuild from mise.lock
mise use --global node@26    # writes to conf.d/20-tools.toml
mise upgrade                 # refresh ranges + lockfile (also run by topgrade)
mise lock --global           # refresh the global lockfile without installing
mise lock --global --check   # CI: fail if mise.lock is stale
mise prune --dry-run         # preview unused versions
mise fmt --all               # format every loaded mise config file
mise tasks validate          # validate global tasks and templates
```

`mise settings set <key>=<value>` writes to `config.toml`. New tools added with
`mise use --global` are routed to `conf.d/20-tools.toml` via
`[settings.write_targets]`.

## Profiles

`conf.d/10-profile.toml` is generated from `definitions/profiles.toml` by
`just generate`. The active host profile defaults to `workstation`; the other
hosts are `minimal` and `server`. Each host profile selects additive
toolchain features from `definitions/profiles.toml` and a system package/cask
view from `manifests/sources/`. The repository `.mise.toml` tools and
`required_tools` stay active. The generated file narrows mise tools with
`disable_tools`; uv tools are filtered through `manifests/uv-tools.active.txt`.
`DOTFILES_FEATURES` can add toolchain features for one generation without
changing the host's package manifests.

## Version and security policy

- Version requests live in TOML; exact versions, URLs and checksums live in
  `mise.lock`. `pin = false` keeps ranges intact while the lockfile pins builds.
- The v5 lockfile requires the dependency sidecars under `locks/`; they are
  tracked and deployed with `mise.lock`. Bootstrap pins mise `2026.12.12` on
  Linux so the installer cannot select an older release that cannot read v5.
- Erlang uses `erlang.compile = true`: its Ubuntu precompiled build is not
  portable to the Debian, Fedora and Arch clean-rooms, so the lockfile records
  a source build for all four platforms.
- `minimum_release_age = "24h"` delays newly published releases. Provenance,
  attestation and checksum verification are explicitly enabled in
  `config.toml`.
- `prefer_offline` is left unset. mise enables it for read-only commands, while
  installs and upgrades resolve fresh versions.
- Global lockfile platforms are limited to `macos-arm64`, `macos-x64`,
  `linux-x64` and `linux-arm64`. Project lockfiles inherit these as defaults.
- `dsh` is a mise-managed tool. Never reinstall it with `npm install -g`: npm
  globals inside a mise-managed Node are removed when Node is upgraded.
- `dsh` publishes only prerelease versions; its request uses
  `prerelease = true` so `latest` resolves correctly and topgrade does not
  report a missing version.
- `miserc.toml` ignores `~/pCloud Drive/**` because cloud-synced workstation
  backups contain old `.tool-versions` files that are not projects.
- Tools that lack a build on one of the locked platforms declare their `os`
  support (`atuin`, `delta`, `lnav`: no macOS x64; `procs`: no Linux arm64), so
  `mise lock --global --check` stays green.

## Shell integration

`activate_aggressive = true` asks mise to keep its tool directories ahead of
PATH entries added after activation. The v3 zsh setup adds the mise shims in
`home/dot_zshenv`; if `mise doctor` warns that Homebrew or `~/.local/bin`
precedes mise, adjust that ordering.

## Tasks

Global tasks are executable scripts in `tasks/`:

```sh
mise run format-all --check     # format check in the current directory
mise run format-all             # format in place
mise run lint-all               # lint JS/TS, JSON, CSS, Python, Shell, Dockerfiles
mise run lint-all --fix         # apply safe fixes where supported
mise run audit-security .       # SBOM + vulnerability/secret/misconfig scan
mise run audit-security . --strict --sbom sbom.cdx.json
```

All three run from the directory where they are invoked, use usage specs
(`mise run <task> --help`), and install their tools through task templates when
needed. Tags allow `mise run --tag lint` / `mise run --tag format`.

Task templates available to project tasks with `extends = "<name>"`:

| Template         | Tools                                              | Tags       |
| ---------------- | -------------------------------------------------- | ---------- |
| `formatters`     | biome, fd, ruff, stylua, taplo                     | `format`   |
| `linters`        | biome, fd, hadolint, ripgrep, ruff, shellcheck     | `lint`     |
| `devsecops`      | cosign, syft, trivy                                | `security` |
| `cloud-ops`      | awscli, helm, kubectl, terraform                   | `cloud`    |
| `rust-cli-tools` | bat, eza, fd, ripgrep (+ `RUST_BACKTRACE=1`)       | `rust`     |
