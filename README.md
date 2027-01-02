<!--
@file        README.md
@description Public overview of dotfiles v3: philosophy, features,
              provisioning, architecture, SSOT, validation, and security.
@author      ca971
@license     MIT
@since       2026-12-17
@see         docs/ARCHITECTURE.md, docs/SSOT.md, AGENTS.md
-->

<div align="center">

<h1>dotfiles <sup>v3</sup></h1>

<p><strong>A workstation that behaves like infrastructure: reproducible
provisioning, typed shell data, clean-room validation, and no plaintext secrets in Git.</strong></p>

<p>
  <a href="https://github.com/ca971/dotfiles/actions/workflows/ci.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/ca971/dotfiles/ci.yml?branch=main&amp;style=flat-square&amp;label=CI&amp;cacheSeconds=300" alt="CI status">
  </a>
  <a href="https://github.com/ca971/dotfiles/actions/workflows/macos.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/ca971/dotfiles/macos.yml?branch=main&amp;style=flat-square&amp;label=macOS&amp;cacheSeconds=300" alt="macOS status">
  </a>
  <a href="https://github.com/ca971/dotfiles/actions/workflows/linux-cleanroom.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/ca971/dotfiles/linux-cleanroom.yml?branch=main&amp;style=flat-square&amp;label=Linux%20clean-room&amp;cacheSeconds=300" alt="Linux clean-room status">
  </a>
  <a href="https://github.com/ca971/dotfiles/actions/workflows/macos-cleanroom.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/ca971/dotfiles/macos-cleanroom.yml?branch=main&amp;style=flat-square&amp;label=macOS%20clean-room&amp;cacheSeconds=300" alt="macOS clean-room status">
  </a>
</p>

<p>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-2ea44f?style=flat-square" alt="License: MIT"></a>
  <a href="https://www.chezmoi.io/"><img src="https://img.shields.io/badge/deploy-chezmoi-7c3aed?style=flat-square" alt="Deployment: chezmoi"></a>
  <a href="https://mise.jdx.dev/"><img src="https://img.shields.io/badge/toolchain-mise-2563eb?style=flat-square" alt="Toolchain: mise"></a>
  <a href="https://just.systems/"><img src="https://img.shields.io/badge/tasks-just-000000?style=flat-square" alt="Task runner: just"></a>
  <a href="#validation-and-ci"><img src="https://img.shields.io/badge/tests-Bats-2ea44f?style=flat-square" alt="Bats tests"></a>
  <a href="https://github.com/ca971/dotfiles/commits/main"><img src="https://img.shields.io/github/last-commit/ca971/dotfiles?style=flat-square&amp;label=last%20commit" alt="Last commit"></a>
</p>

<p><sub>Active v3 &middot; v1/v2 archived &middot; zsh-first &middot; XDG-native &middot; test-isolated</sub></p>

</div>

---

## Why this repository

This is the active v3 of my personal macOS, Linux, BSD and Windows workstation. It rebuilds a
machine from a clean state with a small, explicit surface: one provisioning
entry point, one task runner, one place for shell data, and a validation path
that never touches the live user environment.

- **Bootstrap.** `install.sh` installs OS prerequisites, clones the repository
  and hands off to `bootstrap.sh`, which installs the toolchain, applies the
  chezmoi source, installs packages and Linux Flatpak apps, installs Nix for
  the workstation profile and installs uv tools plus Hermes Agent when the ai
  feature is active.
- **Declare.** Shell data, machine profiles and toolchain features live as typed TOML in
  `definitions/`; generated files are tracked, deployed by chezmoi and checked
  for drift.
- **Verify.** 384 Bats tests, static checks, clean-room workflows and an
  explicit set of guardrails make a rebuild boring in the best way.

> A workstation should be reproducible from a clean machine and reviewable
> like application code. If the disk dies, the rebuild should be uneventful.

The v1 and v2 trees are archived references and must not be modified.

## Contents

- [At a glance](#at-a-glance)
- [Quick start](#quick-start)
- [Cheat sheet](#cheat-sheet)
- [Inside the repository](#inside-the-repository)
- [Architecture](#architecture)
- [Git hooks](#git-hooks)
- [Git configuration](#git-configuration)
- [SSH agent](#ssh-agent)
- [PATH handling](#path-handling)
- [Daily workflow](#daily-workflow)
- [SSOT and profiles](#ssot-and-profiles)
- [Neovim](#neovim)
- [Terminal emulators](#terminal-emulators)
- [Herdr](#herdr)
- [gwq](#gwq)
- [Validation and CI](#validation-and-ci)
- [Security and privacy](#security-and-privacy)
- [Documentation](#documentation)
- [License](#license)

## At a glance

| Area | Count | Where |
| --- | ---: | --- |
| Tool integrations | 68 | [`tools/`](tools/) |
| Zsh function libraries | 16 | [`functions/`](functions/) |
| Alias definitions | 307 | [`definitions/aliases.toml`](definitions/aliases.toml) |
| Environment variables | 80 | [`definitions/env.toml`](definitions/env.toml) |
| Zinit plugin definitions | 10 | [`definitions/plugins.toml`](definitions/plugins.toml) |
| Machine profiles | 3 | [`definitions/profiles.toml`](definitions/profiles.toml) |
| Toolchain features | 7 | [`definitions/profiles.toml`](definitions/profiles.toml) |
| Neovim host profiles | 3 | [`home/dot_config/nvim/lua/users/`](home/dot_config/nvim/lua/users/) |
| Neovim core tests | 16 | [`home/dot_config/nvim/tests/`](home/dot_config/nvim/tests/) |
| Terminal configuration roots | 2 | [`home/dot_config/ghostty/`](home/dot_config/ghostty/), [`home/dot_config/wezterm/`](home/dot_config/wezterm/) |
| Zsh core modules | 8 | [`home/dot_config/zsh/core/`](home/dot_config/zsh/core/) |
| Bats tests | 384 | [`tests/`](tests/) |
| GitHub Actions workflows | 12 | [`.github/workflows/`](.github/workflows/) |

Counts reflect the checked-in definitions and the repository at 2026-12-22.

## Quick start

A fresh machine needs network access, `curl`, and an admin account (`root` or
`sudo` on Linux). The prerequisite installer brings in the platform basics;
`bootstrap.sh` then applies the rest.

### One-liner

```sh
curl -fsSL https://raw.githubusercontent.com/ca971/dotfiles/main/install.sh | bash
```

Read [`install.sh`](install.sh) before piping it to a shell. It fetches the
shared prerequisite installer from the raw URL, clones the repository and hands
off to `bootstrap.sh`.

### Manual install

```sh
git clone https://github.com/ca971/dotfiles.git ~/dev/src/github.com/ca971/dotfiles
cd ~/dev/src/github.com/ca971/dotfiles
sh bootstrap.sh
```

For a fork or mirror, override `DOTFILES_REPO`, `DOTFILES_BRANCH` or
`DOTFILES_RAW_BASE` for the one-liner and `install.sh`. To skip the full
system-package, Nix and uv phases while keeping the prerequisites, run:

```sh
DOTFILES_SKIP_PACKAGES=1 sh bootstrap.sh
```

OS prerequisites are still installed; only the manifest, Flatpak, pCloud, Nix,
uv and Hermes stages are skipped. [`just packages`](justfile) re-runs the
system, Flatpak, pCloud and uv stages later, `just install-nix` retries the
workstation-gated Nix step, and `just install-hermes` retries the
ai-feature-gated Hermes step. Flatpak apps can be replayed alone with
`just install-flatpak-apps`.

For an already-provisioned host, `--fast` skips the prerequisite installer and
every package phase while still running the mise toolchain and `chezmoi apply`:

```sh
sh bootstrap.sh --fast
```

`--full` (the default) runs the package phases again for deliberate updates.

### Platform coverage

macOS uses Xcode Command Line Tools and Homebrew, with optional Mac App Store
and VS Code extension manifests. Linux uses the detected apt, dnf or pacman
manager. The installer skips Mac App Store apps when `mas` is not signed in and
VS Code extensions when the `code` CLI is unavailable.

On Linux, `workstation` installs the native `flatpak` package and then the
per-user Flathub applications from the generated `flatpak-apps.active.txt`
manifest. `minimal` and `server` have no Flatpak entries. This GUI phase is
installed only on Linux and skipped by clean-room containers with
`DOTFILES_SKIP_FLATPAK=1`.

The `workstation` profile installs Determinate Nix with a pinned installer and
per-platform SHA-256; `minimal` and `server` leave it untouched. Clean-room
jobs skip this system-wide step to keep their isolated HOME and container runs
reproducible. Determinate Nix supports Apple Silicon macOS and Linux; Intel
macOS is skipped with a warning.

On macOS, bootstrap also adds the active user to Nix's `trusted-users` in
`/etc/nix/nix.custom.conf`, takes a timestamped backup before editing, restarts
the Determinate Nix daemon, and verifies the effective setting. The operation
is idempotent and can be replayed with `just install-nix-trust`; skip it with
`DOTFILES_SKIP_NIX_TRUST=1`.

Topgrade's built-in `nix` step is disabled because it bundles the deprecated
`nix-channel` command. A narrow custom step still runs the Determinate Nix
runtime self-upgrade; Nix profiles remain managed by the pinned bootstrap
installer.

Hermes Agent is not available in mise. Its upstream Python bootstrap is pinned
to release v1.1.2, its commit and the installer checksum, and runs only when
the `ai` toolchain feature is active.

The supported routes are exercised by the clean-room workflows:

- macOS: isolated HOME, `full` and `smoke` modes.
- Linux: fresh Debian, Fedora and Arch containers.
- BSD: FreeBSD, OpenBSD and NetBSD virtual machines (`bsd.yml`); see
  [`docs/PLATFORMS.md`](docs/PLATFORMS.md).

<details>
<summary><strong>Installer and generator controls</strong></summary>

| Variable | Default | Effect |
| --- | --- | --- |
| `DOTFILES_DIR` | `~/dev/src/github.com/ca971/dotfiles` | Clone destination in `install.sh`. |
| `DOTFILES_REPO` | `https://github.com/ca971/dotfiles.git` | Git source in `install.sh`. |
| `DOTFILES_BRANCH` | `main` | Branch cloned by `install.sh`. |
| `DOTFILES_RAW_BASE` | raw URL for the branch | Base URL for the remote prerequisite script. |
| `DOTFILES_SKIP_PACKAGES` | unset | Set to `1` to skip system packages, Flatpak apps, pCloud Desktop, Nix, uv tools and Hermes Agent in `bootstrap.sh`. |
| `DOTFILES_SKIP_NIX` | unset | Set to `1` to skip the workstation-gated Nix installation independently. |
| `DOTFILES_SKIP_NIX_TRUST` | unset | Set to `1` to skip the macOS Nix trusted-users configuration independently. |
| `DOTFILES_SKIP_PCLOUD` | unset | Set to `1` to skip the workstation-gated macOS pCloud Desktop installation independently. |
| `DOTFILES_SKIP_FLATPAK` | unset | Set to `1` to skip the Linux Flatpak application phase independently. |
| `DOTFILES_SKIP_HERMES` | unset | Set to `1` to skip the ai-feature-gated Hermes Agent installation independently. |
| `DOTFILES_PACKAGE_MANAGER` | auto-detected | Force `apt`, `dnf` or `pacman` for prerequisite and system packages. |
| `DOTFILES_PROFILE` | `workstation` | Host profile used by `scripts/generate.py`; it selects the system manifests and feature set. `workstation` installs Nix; the `ai` feature installs Hermes Agent during bootstrap. |
| `DOTFILES_FEATURES` | unset | Comma/space-separated toolchain features added to the profile for one generation. |
| `DOTFILES_PREREQ_SHA256` | pinned in `install.sh` | Override the expected remote prerequisite checksum for a fork or mirror. |

</details>

After bootstrap, the managed files are already applied. Use `just plan` to
inspect drift, `just apply` to re-apply, and `just check` to validate the
result.

## Cheat sheet

[`docs/CHEATSHEET.md`](docs/CHEATSHEET.md) is the practical one-page reference
for daily commands, change locations, Git/signing, SSH agent, tmux and
troubleshooting. In a shell run `dotfiles-cheatsheet` (or
`dotfiles-cheatsheet <pattern>` to search it); from the repository,
`just cheatsheet` opens the same reference. `dotfiles-cheatsheet --dot`
opens the v3 `dot` CLI reference and the legacy audit. `dotfiles-aliases`
lists the aliases and zsh/fish functions with their descriptions; pass a
pattern to filter names and descriptions, or use `--json` for scripting.

## Inside the repository

| Capability | What it gives you |
| --- | --- |
| **Reproducible provisioning** | `install.sh` → prerequisites → `bootstrap.sh` → chezmoi, mise, system packages, Flatpak apps, uv tools and Hermes Agent. |
| **Typed SSOT** | Aliases, environment, init, plugins and profiles are defined once in TOML and generated into tracked shell and mise fragments. |
| **Machine profiles** | Three host profiles (`minimal`, `server`, `workstation`) select the system package/cask manifests and composable toolchain features. `workstation` is the default and includes the AI, DevOps and data capabilities; `server` is headless. |
| **Deep zsh layer** | Eight core modules plus platform detection, history, completion, keybindings, security, performance and local overrides; rare tool integrations load on demand (`load-tool <tool>` forces one), while the active terminal stays eager. |
| **Polyglot compatibility** | Bash, Fish, Nushell and PowerShell 7 adapters with a documented support contract in [`docs/SHELLS.md`](docs/SHELLS.md) and generated native environment, PATH and alias fragments. |
| **Stateful workstation, stateless repo** | System package snapshots for Homebrew, Mac App Store, VS Code, Debian/Ubuntu, Fedora, Arch and uv live in `manifests/`; Linux GUI apps live in a tagged Flathub manifest. |
| **Safety rails** | SSH configuration, GPG config, Git templates and hooks, commit hygiene and explicit local-only paths. |
| **Clean-room confidence** | Lint, 384 Bats tests, macOS CI and isolated clean-room runs for macOS and three Linux distributions. |
| **Embedded Neovim** | The canonical Neovim configuration lives in `home/dot_config/nvim/`; its host profile follows the dotfiles profile via a generated module. |
| **Terminal configurations** | Ghostty and WezTerm are deployed from `home/dot_config/ghostty/` and `home/dot_config/wezterm/`; both applications remain workstation-only package entries. |

<details>
<summary><strong>Full configuration inventory</strong></summary>

**Shell and terminal**

- zsh as the primary shell: XDG setup, eight core modules, platform and
  distribution detection, history, completion, keybindings, security,
  performance, login/logout hooks, PATH management and gitignored local
  overrides.
- Bash, Fish, Nushell and PowerShell 7 adapters following the contract in
  [`docs/SHELLS.md`](docs/SHELLS.md). The Bash and Fish compatibility loaders
  remain in `shells/`; Nushell is configured directly from `home/`.
- Starship themes and the shared theme resolver (contract in
  [`docs/STARSHIP.md`](docs/STARSHIP.md)), Atuin history, fzf, zoxide, direnv,
  eza, bat, fd, ripgrep, vivid and thefuck.
- Modular tmux configuration with tpm-rs, scripts, templates and usage docs.

**Developer experience**

- 68 tool integrations and 13 function libraries under `tools/` and
  `functions/`; rare integrations are registered for lazy loading.
- Git configuration template, managed hooks, ignore/attributes, commit template
  and cheatsheet helper.
- Optional Nix flake limited to development shells (`devShells`), pinned by
  `flake.lock`; installed by bootstrap for the `workstation` profile via a pinned
  Determinate Nix installer. On macOS, the active user is also added to
  Nix's `trusted-users` so user-level cache and retention settings apply.
- Zsh completions come from Homebrew's linked `site-functions` and Carapace;
  the redundant per-command zinit and cache generators have been removed. Nix
  completions come from the Nix profile's `share/zsh/site-functions` directory,
  so the historical manual symlink is no longer required.
- The AI CLI stack — Claude Code, Codex, OpenCode, Pi Harness, Gemini CLI,
  DeepSeek Harness (`dsh`), Herdr and Ollama — is managed by mise and enabled by
  the `ai` toolchain feature, which `workstation` includes.
  Hermes Agent uses a separate release-pinned upstream bootstrap because mise
  has no package for it; it is enabled by the same feature.
- Their desktop companions — Hermes Agent Desktop, OpenCode, DeepSeek Harness
  and Ollama.app — are macOS Homebrew casks in `manifests/Brewfile`, alongside
  the existing Codex desktop app.
- `libgit2` is kept in the macOS Brewfile because the topgrade Cargo helper
  (`cargo-install-update`) links against it. A topgrade post-update helper,
  `bin/restart-ollama.sh`, restarts Ollama.app if its daemon is still on the
  previous version before syncing models.
- pnpm global build permissions live in `~/.config/pnpm/config.yaml` under
  `globalPackagesConfig.permissions`, replacing the deprecated build settings
  in the global `pnpm-workspace.yaml`.
- `manifests/uv-tools.txt` pins uv tools exactly, except `yt-dlp`
  (`>=2026.12.12`) so topgrade's `05 - Update yt-dlp` step can install newly
  published releases. The global mise lockfile is format v5 and records forge
  repository IDs; its dependency sidecars live under `~/.config/mise/locks/`,
  and the Linux bootstrap pins mise `2026.12.12` to read that format. Erlang is
  built from source so the lock is portable across the Linux clean-rooms.
- pCloud Desktop has no maintained official Homebrew cask. Its signed upstream
  package is installed on macOS by `scripts/install-pcloud-desktop.sh`, pinned
  to version 4.3.6 and a SHA-256.
- Global mise configuration, tasks and task templates.
- `bin/ollama-sync.py` for pinned, RAM-safe and MLX-aware Ollama model
  inventory synchronization; interactive pull output is captured so concurrent
  Ollama pulls cannot leave terminal-query replies in the shell prompt.

**System and runtime**

- Ruby/Bundler, Colima, uv, GPG configuration, yt-dlp with the bgutil plugin,
  topgrade, SSH configuration fragments and allowed signers.
- `.hushlogin`, Bundler and gem settings, Atuin theme, FZF and Starship themes.

**Package state**

- Homebrew, Mac App Store and VS Code manifests; Debian/Ubuntu, Fedora and Arch
  package lists; uv tool manifest; Flatpak app manifest for Linux.

**Source of truth**

- `definitions/aliases.toml`, `env.toml`, `init.toml`, `plugins.toml` and
  `profiles.toml` feed `scripts/generate.py`; generated zsh fragments, the mise
  profile, the active uv list, the active system package/cask manifests and
  the active Flatpak app list are tracked.

**Quality**

- 384 Bats tests, ShellCheck and shfmt checks, generator drift checks,
  pre-commit hygiene, CI on Ubuntu and macOS, plus clean-room validation for
  macOS, Debian, Fedora and Arch.

</details>

A small utility worth calling out:

```sh
python3 ~/dev/src/github.com/ca971/dotfiles/bin/ollama-sync.py --dry-run
```

## Architecture

The provisioning path separates deployment, toolchain management, package
state and verification so each concern has one owner.

### Provisioning flow

```mermaid
flowchart TD
    A["install.sh"] --> B["OS prerequisites"]
    B --> C["bootstrap.sh"]
    C --> D["chezmoi apply"]
    C --> E["mise toolchains"]
    C --> F["System packages"]
    C --> G["uv tools"]
    F --> H["manifests/<br/>brew, mas, VS Code, apt, dnf, pacman"]
    G --> I["manifests/uv-tools.active.txt"]
    J["definitions/*.toml"] --> K["scripts/generate.py"]
    K --> L["generated zsh fragments"]
    K --> M["mise profile"]
    K --> N["Neovim host profile"]
    K --> I
    L --> D
    M --> E
    N --> D
```

### Repository map

```text
.
├── .github/workflows/   CI and clean-room validation
├── bin/                 repository utilities
├── definitions/         TOML SSOT: aliases, env, init, plugins, profiles
├── docs/                architecture, SSOT, audit, inventory, migration
├── functions/           13 zsh function libraries
├── compat/              frozen v1 theme data
├── home/                chezmoi source root
├── manifests/           package snapshots and uv manifests
├── scripts/             installers, maintenance helpers and the generator
├── shells/              Bash and Fish compatibility tree
├── tests/               384 Bats tests
├── themes/              Starship themes and shared resolver
├── tools/               68 tool integrations
├── .mise.toml           repository toolchain
├── bootstrap.sh         apply and provision an existing checkout
├── install.sh           first-install entry point
└── justfile             single task interface
```

### Design principles

- **Deploy, don't link.** chezmoi owns file deployment from `home/`; there is no
  custom symlink engine to maintain.
- **Pin the toolchain.** mise owns repository and global tool versions; the
  bootstrap uses a lockfile for repeatable installs.
- **One task interface.** `just` is the entry point for humans and CI; do not
  add a second runner.
- **Keep state outside Git; encrypt static secrets explicitly.** Histories,
  caches and machine-local files live under XDG paths or `local/`. A small
  static set may use chezmoi `encrypted_*.age` sources; the age identity,
  private keys and session credentials stay outside Git. See
  [`docs/SECRETS.md`](docs/SECRETS.md).
- **Generate, don't hand-edit.** Derived files are tracked intentionally and
  checked for drift in CI.
- **Validate in isolation.** Tests use a temporary HOME and clean homes; they
  never modify the live environment.

## Git hooks

The one authoring source is `home/dot_config/git/hooks/`; chezmoi deploys it to
`~/.config/git/hooks/` and the global `core.hooksPath` makes every existing or
new repository run those hooks directly. There are no per-repository copies to
maintain. `git hooks` shows the effective path, `git hooks --check`
validates the setup, and `git hooks --all` runs the pre-commit checks on every
file in HEAD. The check runs in `just doctor`. The old
`ca971/git-templates` repository is deprecated. See
[`docs/GIT-HOOKS.md`](docs/GIT-HOOKS.md) for the complete model.

## Git configuration

`~/.gitconfig` is a small include root; signing, core/workflow, UI, services,
maintenance and aliases live in modular files under
`home/dot_config/git/config.d/`. Identity lives in
`~/.config/git/local.gitconfig`, deployed from an age-encrypted chezmoi source
(see [`docs/SECRETS.md`](docs/SECRETS.md)). See
[`docs/GIT-CONFIG.md`](docs/GIT-CONFIG.md) for the layout, policy choices and
safer destructive aliases.
`git signing-doctor` (included in `just doctor`) verifies the signing identity,
key restrictions and `allowed_signers` coherence.
Commit signing is two-tier: a daily software ed25519 key
(`id_signing_ed25519`, loaded in the agent with an 8h TTL) and the YubiKey
FIDO2 keys (`id_yubikey_1`, `id_yubikey_2`) for tags/releases and critical
commits (`git yktag`, `git ykcommit`). The previous shared key is only
accepted for pre-rotation history via a `valid-before` cutoff.

## SSH agent

macOS uses only the launchd `com.openssh.ssh-agent`; login shells never start
a second agent. The signing key is loaded on demand with
`git signing-load` and an 8h TTL; `git signing-doctor --agent` checks the
agent, loaded identities and key usability. Linux keeps a state-file fallback
with socket validation and a default TTL. See
[`docs/SSH-AGENT.md`](docs/SSH-AGENT.md).

## PATH handling

Shells normalize `PATH` on interactive startup and on login, including
non-interactive login shells. Empty, relative, duplicate and missing-directory
entries are removed. Known managed directories are ordered before the OS
fallback:

1. user scripts (`~/dev/tools/bin`, `$DOTFILES_DIR/bin`, `~/bin`);
2. mise shims and Homebrew/GNU tools;
3. `~/.local/bin`, Cargo/Go/gem/pnpm/mix/Bun/OpenCode and zinit helpers;
4. Nix profiles and Linux Flatpak/snap exports;
5. standard system directories, then any remaining valid entries from the
   incoming PATH.

The ordered candidates live once in `definitions/path.toml`; the generator
emits shell-native lists for zsh/Bash, Fish and Nushell. All four shells use
**mise shims**, not `mise activate`. The Fish snippet
`conf.d/00-mise-shims.fish` sets `MISE_FISH_AUTO_ACTIVATE=0` so Homebrew's
vendor hook cannot expand every individual mise install directory. Local
overrides are kept; `local.env` is sourced after the generated environment.

For a readable view, use `pathshow` (also available as `show_path`):

```text
$ pathshow
PATH: 29 entries, 0 duplicate(s), 0 missing, 0 empty, 0 relative

  #  class     directory
  1  user      ~/.lmstudio/bin
  2  user      ~/dev/tools/bin
  3  user      ~/dev/src/github.com/ca971/dotfiles/bin
  4  user      ~/bin
  5  mise      ~/.local/share/mise/shims
  6  brew      /opt/homebrew/opt/make/libexec/gnubin
  ...
```

`pathshow --check` exits 1 when PATH has duplicate, missing, empty or relative
entries; `pathshow --raw` prints the raw colon-separated value. `echo $PATH`
remains the raw format, now without the accumulated duplicates and orphans.

## Secondary shells

Zsh is the primary shell. Bash, Fish, Nushell and PowerShell 7 are supported
secondary shells. Their shared contract
(startup, environment, prompt, history, completion, tool hooks, local
overrides and tests) and the current scorecard live in
[`docs/SHELLS.md`](docs/SHELLS.md). A shell is not considered supported because
a file exists: it must pass its syntax and isolated runtime tests.
Post-Lot 4 contract scores: **Bash 8.0**, **Fish 8.5**, **Nushell 8.0**,
**PowerShell 8.0**. The scorecard also lists the limits behind those scores.

## Daily workflow

| Command | Purpose |
| --- | --- |
| `just plan` | Show the chezmoi diff without changing anything. |
| `just apply` | Apply the managed files to `$HOME`. |
| `just doctor` | Verify syntax, local permissions, generated-file drift, lockfiles and the applied state. |
| `just check` | Run ShellCheck, shfmt, `docs-check`, the full Bats suite, `nvim-check`, `terminal-check`, `herdr-check` and `smoke`. |
| `just docs-check` | Validate documentation links, test counts, README docs coverage and the weighted scorecard. |
| `just test` | Run the Bats suite alone. |
| `just lint` | Run ShellCheck and shfmt alone. |
| `just nvim-check` | Run the Neovim core tests, StyLua and luacheck when installed. |
| `just smoke` | Start interactive zsh in a pseudo-terminal and run the headless Neovim startup smoke. |
| `just security` | Run the Trivy working-tree scan, the gitleaks Git-history scan and the GitHub Actions lint (`actionlint`, `zizmor`). |
| `just lint-actions` | Lint and audit the GitHub workflows with `actionlint` and `zizmor`. |
| `just sbom` | Generate a CycloneDX SBOM of the repository with Syft (`dotfiles-sbom.cdx.json`, gitignored). |
| `just security-history` | Scan all Git history with gitleaks only. |
| `just lock-check` | Verify the repository and deployed-global mise lockfiles. |
| `just drift` | Read-only report of outdated Homebrew/mise tools and installed VS Code extension versions. |
| `just stale-report` | Read-only inventory of legacy dotfiles clones and stale state directories. |
| `just stale-clean [--yes]` | Dry-run (default) or remove the legacy paths listed in `docs/HYGIENE.md`. |
| `git hooks [--check|--all]` | Show the effective hook directory, validate the setup, or check every HEAD file. |
| `just startup` | Measure shell startup (zsh, Bash, Fish, Nushell, PowerShell) against per-shell budgets. |
| `just profile-shell` | Per-function zsh startup profile with `zprof` (where the startup budget goes). |
| `just cheatsheet` | Open the dotfiles quick reference. |
| `dotfiles-aliases [pattern]` | List the aliases and zsh/fish functions with their descriptions. |
| `just generate` | Regenerate shell fragments, the mise profile, the uv list and the active package/app manifests. |
| `just packages` | Re-run the system, Flatpak, pCloud Desktop and uv package installers. |
| `just install-nix` | Install Nix for the workstation profile and apply its macOS trusted-users setting. |
| `just install-nix-trust` | Configure the macOS Nix `trusted-users` setting (and report whether it was already applied). |
| `just install-pcloud` | Install pCloud Desktop on macOS (or report that it is already installed). |
| `just install-flatpak-apps` | Install the active Linux Flathub application list per user (or report that it is already installed). |
| `just install-hermes` | Install Hermes Agent when the ai feature is active (or report that it is already installed). |
| `just audit-local` | Check permissions of `local/` and private Git identity files. |
| `just local-init` | Create the `local/` override SSOT skeleton (idempotent). |
| `just local-validate` | Validate local override permissions, structure and syntax. |
| `just backup-ai` | Create and verify the encrypted AI memory backup. |
| `just backup-local` | Create, verify and upload the encrypted `local/` overrides backup to pCloud with a local stamp. |
| `just backup-local-schedule [--status|--uninstall]` | Install/inspect the daily 10:30 pCloud local-overrides backup timer. |
| `just backup-local-prune [--keep N] [--yes]` | Prune legacy `LOCAL_BACKUP_DIR` archives and sidecars (dry-run by default); pCloud local runs use AI prune. |
| `just backup-local-prune-schedule [--status|--uninstall]` | Install/inspect the legacy local-directory prune timer. |
| `just backup-drill` | Run the non-destructive AI + local restore drills with the recovery identity. |
| `just backup-drill-schedule [--status|--uninstall]` | Install/inspect the weekly Sunday 12:00 restore-drill timer. |
| `just backup-health [--json]` | Report freshness of AI/local backups and the last restore drill; exit non-zero when degraded. |
| `just recover [--dry-run] [--with-secrets] [--force]` | Guided restore of local overrides and AI config/state from pCloud using the recovery identity. |
| `just recovery-drill` | Restore local overrides + AI config/state into a temporary home and verify the total-loss recovery path. |
| `just security-rotation-check [--json]` | Verify age/YubiKey/recovery identities, permissions and tracked backup recipients. |
| `just release --tag vX.Y.Z [--dry-run]` | Validate and create an SSH-signed tag plus GitHub release on clean `main`. |
| `just platform-lock` / `just platform-lock-check` | Refresh/verify the per-platform Homebrew/MAS/VS Code lockfile. |
| `just apps-import-mas [--yes]` | Discover installed MAS apps missing from the source manifest. |
| `just restore-age-identity` | Rebuild the age YubiKey identity/recipients from a plugged YubiKey. |
| `just sync` | Safe fetch/pull used by Topgrade (skips branches without upstream). |
| `just dev-init --root PATH` | Create the non-destructive `~/dev` workspace scaffold. |
| `just restore-local-drill` | Download and decrypt the newest pCloud local-overrides run and compare it with the live `local/`. |
| `just restore-local [--dry-run]` | Restore the local overrides (see `docs/LOCAL-BACKUP.md`). |
| `pathshow` | Display PATH as a readable numbered, classified list with an audit summary. |
| `pathshow --check` | Return exit code 1 if PATH has duplicates, missing, empty or relative entries. |

Recommended loop after changing the repository:

```sh
just generate   # after changing definitions/, path candidates, manifests/sources/ or uv-tools.txt
just check
just security
just plan
just apply
just doctor
just startup
```

## SSOT and profiles

Shell data is defined once in `definitions/` and compiled into tracked files by
`scripts/generate.py`:

| Definition | Generated output |
| --- | --- |
| `definitions/aliases.toml` | `home/dot_config/zsh/generated/aliases.zsh`, `shells/bash/generated/aliases.bash`, `shells/fish/generated/aliases.fish`, `home/dot_config/nushell/generated/aliases.nu`, `home/dot_local/share/powershell/Modules/DotfilesAliases/DotfilesAliases.{psm1,psd1}` |
| `definitions/env.toml` | `home/dot_config/zsh/generated/env.zsh`, `shells/shared/env.generated.sh`, `shells/fish/generated/env.fish`, `home/dot_config/nushell/generated/env.nu`, `home/dot_config/powershell/generated/env.ps1` |
| `definitions/path.toml` | `shells/shared/path-candidates.sh`, `shells/fish/generated/path-candidates.fish`, `home/dot_config/nushell/generated/path-candidates.nu`, `home/dot_config/powershell/generated/path-candidates.ps1` |
| `definitions/init.toml` | `home/dot_config/zsh/generated/init.zsh` |
| `definitions/plugins.toml` | `home/dot_config/zsh/generated/plugins.zsh` |
| `definitions/terminal-fonts.toml` | `home/dot_config/ghostty/conf.d/10-font.conf`, `home/dot_config/wezterm/core/font_spec.lua` |
| `definitions/profiles.toml` | `home/dot_config/mise/conf.d/10-profile.toml`, `home/dot_config/nvim/lua/generated/host_profile.lua`, `manifests/uv-tools.active.txt`, active `manifests/Brewfile*`, Linux package lists and `manifests/flatpak-apps.active.txt` |

Aliases can be gated by tool availability and platform:

```toml
[aliases.eza]
meta = { requires = ["eza"] }
ls = { command = "eza --icons --group-directories-first --color=always" }
```

Edit the definitions, run `just generate`, review `just plan`, and commit both
the source and generated outputs. The generated files carry warnings; do not
edit them by hand.

Three machine profiles are defined in `definitions/profiles.toml`;
`workstation` is active by default. A one-off override is available:

```sh
DOTFILES_PROFILE=server just generate
DOTFILES_PROFILE=minimal DOTFILES_FEATURES="dev ai" just generate
```

These environment variables override the generator for that run. Runtime
installers read the generated profile snapshot, not `definitions/profiles.toml`;
persistent changes are made in `[meta] active` and followed by `just generate`.
When checking a transient override, pass the same variables to `just check`.

| Profile | Machine class | Features |
| --- | --- | --- |
| `minimal` | Essential CLI machine | `core` |
| `server` | Headless server / remote machine | `core`, `diagnostics` |
| `workstation` | Full personal workstation (default) | all features |

The additive features are `core`, `dev`, `devops`, `data`, `ai`, `diagnostics`
and `personal`. The same active profile also selects the embedded Neovim host
profile. A host profile selects system packages and casks from
`manifests/sources/` (each entry carries a `# @profiles:` tag) and lists its
features in `definitions/profiles.toml`. `DOTFILES_FEATURES` adds toolchain
features for one generation without changing the host's package manifests.

The generator validates feature names, rejects unassigned mise/uv tools, and
requires `workstation` to select every feature. Nix and pCloud Desktop are
workstation-only; Hermes Agent is gated by `ai`. Machine-local `local/local.env`
is sourced after the generated environment and has the highest priority. See
[`docs/SSOT.md`](docs/SSOT.md) for the full model.

## Neovim

Neovim is part of the `core` toolchain feature: mise installs the pinned
`0.13.0` binary for `minimal`, `server` and `workstation` on macOS and Linux.
The canonical configuration lives in
[`home/dot_config/nvim/`](home/dot_config/nvim/) and is deployed to
`~/.config/nvim` by chezmoi; there is no separate Neovim installer or repository
clone.

The Neovim host profile is the same profile selected for the dotfiles. The
generator writes the active profile to
`home/dot_config/nvim/lua/generated/host_profile.lua`, which the runtime reads
to select `lua/users/<profile>/` and its settings:

| Profile | Neovim defaults |
| --- | --- |
| `minimal` | Built-in `habamax` theme, no animations, reduced language set, optional UI/editor plugins disabled, no AI or automatic LSP installation. |
| `server` | No animations, AI, LazyVim extras or automatic LSP installation; desktop-only extras disabled while keeping the core editor stack. |
| `workstation` | Full default Neovim Enterprise configuration. |

Change the profile in `definitions/profiles.toml` and regenerate, or use a
one-off override, then apply:

```sh
DOTFILES_PROFILE=server just generate
just apply
```

`just nvim-check` runs the core Nvim test suite, StyLua and luacheck when
installed. The full plugin integration test is:

```sh
cd ~/dev/src/github.com/ca971/dotfiles/home/dot_config/nvim
bash tests/integration.sh
```

It verifies every lock entry, loads the installed plugin set and requires a
clean checkhealth.
See [`docs/NVIM.md`](docs/NVIM.md) for the full model, validation and runtime
profile-switch behaviour.

## Terminal emulators

Ghostty and WezTerm are also dotfiles-managed: the canonical configurations live
in [`home/dot_config/ghostty/`](home/dot_config/ghostty/) and
[`home/dot_config/wezterm/`](home/dot_config/wezterm/), and chezmoi deploys them
to `~/.config/ghostty` and `~/.config/wezterm`. There is no separate installer
or repository clone.

The existing package manifests remain the installation source: Ghostty is a
macOS Homebrew cask; WezTerm is a macOS Homebrew cask and a Linux Flatpak app.
Both select the `workstation` profile only, so they have no server/minimal
configuration variants.

Ghostty uses its numbered `conf.d/` modules, `theme/` palette engine and
`scripts/sync-theme.lua`. Ghostty and WezTerm fonts are generated from
`definitions/terminal-fonts.toml` (JetBrainsMono Nerd Font Mono primary with
CaskaydiaCove and Iosevka Nerd Font fallbacks). Machine-local overrides for
both terminals live only in `~/dev/src/github.com/ca971/dotfiles/local` (`ghostty/99-local.conf` and
`wezterm/{settings,colors,keybindings,themes}.lua`); see
[`docs/LOCAL-OVERRIDES.md`](docs/LOCAL-OVERRIDES.md).

`just terminal-check` runs StyLua, optional luacheck and the native Ghostty and
WezTerm validators when those binaries are available. The Ghostty 1.4.0 audit
and 9.5/10 scorecard are in
[`docs/GHOSTTY-AUDIT.md`](docs/GHOSTTY-AUDIT.md), and the WezTerm audit
(9.6/10) is in [`docs/WEZTERM-AUDIT.md`](docs/WEZTERM-AUDIT.md); see
[`docs/TERMINALS.md`](docs/TERMINALS.md) for the module maps, validation details
and migration boundaries.

## Herdr

Herdr is the agent terminal workspace manager. It is installed through mise as
part of the `ai` toolchain feature (`workstation`); server/minimal profiles only
get it when the `ai` feature is explicitly added. Its tracked config lives in
[`home/dot_config/herdr/config.toml`](home/dot_config/herdr/config.toml) and is
deployed to `~/.config/herdr/config.toml`.

The managed configuration uses the Tokyo Night theme, matches the tmux prefix
with `ctrl+space` plus Herdr's default `ctrl+b`, and adds prefix-free
`ctrl+alt` navigation plus tmux-style workspace, tab, split and resize keys
enriched from craftzdog's Herdr profile. It also sets a live window title, a
collapsed compact sidebar with a Claude session-summary row, a bottom tab bar,
a lazygit pane/popup, system notifications, agent restore and pane history.
The completion is generated and cached by [`tools/herdr.zsh`](tools/herdr.zsh);
workspace reordering uses the `herdr-move-workspace` helper. Six popular
workflow plugins are installed (Plugin Manager, reviewr, Annotate, File
Viewer, Auto Title, Bar) with tracked plugin-action keybindings; the Plugin
Manager (`prefix+alt+p`) browses and installs from the marketplace
(`prefix+alt+p` then `m`).

```sh
just herdr-check              # herdr config check against the tracked config
HERDR_CONFIG_PATH="$PWD/home/dot_config/herdr/config.toml" \
  mise exec -- herdr config check
herdr integration status      # optional per-agent lifecycle/session hooks
```

See [`docs/HERDR.md`](docs/HERDR.md) for first use, keybindings and agent
integration details. The binary is pinned through the global mise lock; update
it through the dotfiles toolchain, not with `herdr update`.

## gwq

[`gwq`](https://github.com/d-kuro/gwq) is the Git worktree manager with a
built-in fuzzy finder. Version 0.1.2 comes from mise through the aqua backend
(`gwq = "aqua:d-kuro/gwq"`) and belongs to the `dev` feature. Its tracked
config lives in [`home/dot_config/gwq/config.toml`](home/dot_config/gwq/config.toml)
and is deployed to `~/.config/gwq/config.toml`.

Worktrees are created under `~/dev/worktrees` with
`{{.Host}}/{{.Owner}}/{{.Repository}}={{.Branch}}` naming, preview/extras
enabled, and Zsh shell integration selected with `cd.launch_shell = false` and
`cd.auto_cd_on_add = true`. [`tools/gwq.zsh`](tools/gwq.zsh) caches
`gwq completion zsh`, including the `gwq cd`/`gwq add` directory-changing
wrapper, and invalidates it when the config changes. Per-repository `.gwq.toml`
files can add `copy_files` and `setup_commands` but are trusted only after
gwq's prompt. See [`docs/GWQ.md`](docs/GWQ.md) for workflows and examples.

## Validation and CI

| Workflow | Trigger | What it proves |
| --- | --- | --- |
| [`CI`](.github/workflows/ci.yml) | push, pull request, manual | `just check`, `just security` and `just lock-check` on Ubuntu, plus `check (arm64)` on `ubuntu-24.04-arm`. |
| [`macOS`](.github/workflows/macos.yml) | push, pull request, manual, weekly | `just check`, `just lock-check`, and a non-blocking `just drift` report on the weekly run. |
| [`Linux clean-room`](.github/workflows/linux-cleanroom.yml) | weekly, manual, pull request | Full bootstrap in fresh Debian, Fedora and Arch containers, including doctor, lock-check and startup budget. |
| [`macOS clean-room`](.github/workflows/macos-cleanroom.yml) | weekly, manual | `install.sh` in an isolated HOME, in `full` or `smoke` mode; also checks doctor, lock-check and startup. |
| [`BSD`](.github/workflows/bsd.yml) | weekly, manual, pull request | FreeBSD, OpenBSD and NetBSD virtual machines: syntax, platform detection and the BSD Bats tests. |
| [`Windows`](.github/workflows/windows.yml) | weekly, manual, pull request | `windows-latest`: PowerShell parsing, winget manifest and the Windows profile loader tests. |
| [`WSL`](.github/workflows/wsl.yml) | weekly, manual, pull request | Ubuntu in WSL on `windows-latest`: `/proc/version` signature, zsh platform detection (`wsl`), platform module load, then the full `just check` inside WSL. |
| [`Update review`](.github/workflows/update-review.yml) | weekly, manual | `just drift` report (outdated mise tools) in the step summary. |
| [`Release`](.github/workflows/release.yml) | `v*` tag push | Verify the SSH-signed tag against allowed signers and publish a GitHub release. |
| [`macOS capacity retry`](.github/workflows/macos-capacity-retry.yml) | on macOS workflow failure | Re-runs capacity failures (job never acquired a runner), up to 6 attempts. |

`main` is protected by the active **`main protection` ruleset** (id 30867466):
deletion and force-pushes are blocked, a pull request is required (0 approving
reviews), and the required statuses are `check`, `check (arm64)`,
`check (macOS)`, `check (Windows)` and `clean-room (Windows)` — the jobs that
run on every PR; the path-filtered BSD, Linux clean-room, WSL and Neovim checks
are not required (`strict=false`). The owner account (`ca971`, id 15018684) is
in the bypass list with `bypass_mode = "pull_request"` ("For pull requests
only"): direct pushes are rejected for everyone, and the owner can bypass the
required checks only by merging a pull request (emergency escape hatch).
Classic branch protection was removed when the ruleset was created (rulesets
and classic protection layer, so a ruleset bypass would not override a classic
rule).

The workflow badges at the top report the live workflow status. Locally, run:

```sh
just check   # ShellCheck + shfmt + docs-check + 384 Bats tests + nvim-check + terminal-check + herdr-check + smoke
DOTFILES_SKIP_ENCRYPTED=1 just doctor  # non-interactive: verify non-encrypted targets only
just test    # Bats suite only
just lint    # ShellCheck + shfmt only
just nvim-check # Neovim core tests + StyLua + luacheck
just terminal-check # Ghostty/WezTerm validation + StyLua + luacheck
just herdr-check # Validate the tracked Herdr configuration
just smoke       # interactive zsh PTY smoke + headless Neovim smoke
just security # Trivy working tree + gitleaks Git history
```

Tests redirect `HOME` and all XDG directories to temporary locations. They never
touch the live home, the live tmux server or the archived v1/v2 trees. The
chezmoi-applied test HOME is cached per repository state under `TMPDIR`
(private to the user) and copied per test, which keeps the suite fast on macOS.
`just startup` uses a temporary XDG cache and state, warms the caches once, and
reports the median (p50) and p95 of five runs for zsh, Bash, Fish, Nushell and
PowerShell. The zsh budget is 150 ms (the current live config p50 is ~99.9 ms
under load 3.5; the isolated repository-config run measured ~94.9 ms);
the other default median budgets are 600, 400, 250 and 1000 ms. The benchmark
runs each shell from the temporary directory so a prompt rendered inside a Git
repository does not skew the measurement. `just startup-zsh` measures only zsh;
the full `just startup` measures every shell and runs in the clean-room jobs;
`just startup-zsh` is also enforced on the ARM64 runner and inside WSL.

The tracked baseline in `scripts/shell-startup-baseline.json` (per platform)
fails a run when the median regresses more than 20 % over the recorded
reference. On a busy host (load average above half the CPU count) timings are
reported as advisory instead of failing. `STARTUP_BUDGET_MS` scales the budgets
relative to the 150 ms zsh budget (`600` = ×4; clean-room uses 600 on Linux and
800 on macOS); `--budget-ms` is an absolute override and skips the baseline
check. Secondary shells are measured with a small base PATH and absolute
interpreter paths so the expanded `mise exec` PATH does not distort timing.

On macOS with packages enabled, `just doctor` also checks that the installed
Homebrew packages satisfy `manifests/Brewfile`.

## Security and privacy

- **No plaintext secrets in Git.** Age-encrypted `encrypted_*.age` sources may
  hold a narrow set of static secrets; the identity stays outside Git. SSH
  private keys, signing material and session credentials remain local. See
  [`docs/SECRETS.md`](docs/SECRETS.md).
- **Private by design.** SSH configuration is kept under the private chezmoi
  source; host-specific fragments and credentials are local.
- **Explicit local boundary.** `local/` is gitignored and is the single source
  of truth for machine-local overrides (shell hooks, Ghostty and WezTerm);
  `local/local.env` is the final, highest-priority environment override. The
  overrides are covered by `just backup-local` (age-encrypted, checksummed,
  restore drill verified) and the daily 10:30 `just backup-local-schedule`
  timer; see [`docs/LOCAL-OVERRIDES.md`](docs/LOCAL-OVERRIDES.md)
  and [`docs/LOCAL-BACKUP.md`](docs/LOCAL-BACKUP.md).
- **Local permission audit.** `just audit-local` (also part of `just doctor`)
  fails if `local/` or the local Git identity files are group- or
  world-readable.
- **Pinned supply chain.** GitHub Actions use commit SHAs, clean-room images use
  digests, zinit and its plugins use commits, Nix inputs use `flake.lock`, and
  the remote prerequisite script is verified against a pinned SHA-256. The Nix
  installer is pinned by release version and per-platform SHA-256. The Hermes
  Agent installer is pinned to release v1.1.2, a commit and a SHA-256, and the
  pCloud Desktop package is pinned to version 4.3.6 and its SHA-256. uv tools
  remain exact-pinned except `yt-dlp`, whose lower bound lets topgrade keep it
  current. Dependabot proposes weekly grouped updates for the pinned Actions.
- **Guardrails at commit time.** The managed pre-commit hook checks for backup
  files, large files, credentials (regex scanner and `gitleaks --staged`),
  merge markers, `.env` files and trailing whitespace, with configurable
  timeouts on checker calls. Pre-push revalidation reads pushed snapshots and
  requires an explicit `/dev/tty` confirmation for protected branches; commit
  signature enforcement is opt-in. CI runs Trivy on the working tree and
  gitleaks over Git history.
- **Isolation by default.** Tests and clean-room jobs use disposable homes and
  never operate on the live environment.
- **Honest scope.** AI memory and its generated skills remain in the v2 archive
  because they contain personal memory; their configuration is deliberately
  deferred pending a privacy review. The CLI binaries themselves are installed
  via mise when the `ai` feature is active. Their memory and configuration are
  covered by `just backup-ai`, an age-encrypted and verified archive; see
  [`docs/AI-BACKUP.md`](docs/AI-BACKUP.md). The curated, model-independent
  handoff is [`MEMORY.md`](MEMORY.md), and the backup now also
  includes the raw DeepSeek Harness session transcripts. The open findings and unmanaged
  configuration checklist are tracked in [`docs/AUDIT.md`](docs/AUDIT.md) and
  [`docs/CONFIG-INVENTORY.md`](docs/CONFIG-INVENTORY.md).
- **Reference trees are read-only.** The v1 and v2 archives are historical
  references and must not be modified.

## Documentation

| Document | Contents |
| --- | --- |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | Design goals, module boundaries and key decisions. |
| [`docs/QUICKSTART.md`](docs/QUICKSTART.md) | Five-minute path from a fresh clone to a verified, recoverable workstation. |
| [`docs/THREAT-MODEL.md`](docs/THREAT-MODEL.md) | Assets, adversaries, security boundaries and residual risk. |
| [`docs/RELEASES.md`](docs/RELEASES.md) | Signed release procedure, versioning and verification. |
| [`docs/PLATFORMS.md`](docs/PLATFORMS.md) | Supported platforms, package managers, manifests and CI coverage (macOS, Linux, WSL, BSD, Windows). |
| [`docs/SCORECARD.md`](docs/SCORECARD.md) | Weighted quality scorecard with evidence and known gaps (9.87/10 on 2026-12-31). |
| [`docs/AUDIT-2026-12-31.md`](docs/AUDIT-2026-12-31.md) | Full dotfiles audit: strengths, weaknesses, recommendations and roadmap to 9.8+. |
| [`docs/AI-MEMORY.md`](docs/AI-MEMORY.md) | Curated project memory (symlink to `MEMORY.md`). |
| [`docs/DEV-ENVIRONMENT.md`](docs/DEV-ENVIRONMENT.md) | Reproducible modern `~/dev` workspace: layout, toolchain, migration plan (tracked defaults updated). |
| [`docs/UPDATE-REVIEW.md`](docs/UPDATE-REVIEW.md) | Weekly update-review signal and the manual update procedure. |
| [`docs/CHEATSHEET.md`](docs/CHEATSHEET.md) | Practical command reference for daily dotfiles work. |
| [`docs/WORKFLOW.md`](docs/WORKFLOW.md) | Step-by-step change workflow: edit → generate → check → PR → merge → apply → clean tree. |
| [`docs/SKILLS.md`](docs/SKILLS.md) | DSH Agent Skills shipped by the dotfiles (new-git-repo, skill-creator) and how to add one. |
| [`docs/FISH.md`](docs/FISH.md) | Fish plugins (fisher) and power-user functions. |
| [`docs/COMMANDS.md`](docs/COMMANDS.md) | Inventory and zsh-completion audit of every dotfiles command. |
| [`docs/DOT.md`](docs/DOT.md) | v3 `dot` CLI reference, full legacy audit and command map. |
| [`docs/SHELLS.md`](docs/SHELLS.md) | Secondary-shell support contract, sources and scorecard. |
| [`docs/GIT-HOOKS.md`](docs/GIT-HOOKS.md) | Single-source Git hooks: activation, configuration, diagnostics and legacy cleanup. |
| [`docs/GIT-CONFIG.md`](docs/GIT-CONFIG.md) | Modular Git configuration, identity, safety and policy choices. |
| [`docs/SSH-AGENT.md`](docs/SSH-AGENT.md) | Single-agent macOS model, TTL loading, Linux fallback and cleanup. |
| [`docs/SSH.md`](docs/SSH.md) | `~/.ssh` layout, client hardening (PQ KEX, multiplexing), sshd drop-in. |
| [`docs/YUBIKEY.md`](docs/YUBIKEY.md) | YubiKey 5C NFC hardware identity runbook: FIDO2 SSH keys, age, verification and rotation. |
| [`docs/RESILIENCE.md`](docs/RESILIENCE.md) | Backup 3-2-1 policy, restore drills and the key-rotation runbook. |
| [`docs/GPG.md`](docs/GPG.md) | GPG verification model, keyring trust anchors, hardening and recovery. |
| [`docs/SECRETS.md`](docs/SECRETS.md) | Age-encrypted dotfile secrets, identity boundary and new-machine recovery. |
| [`docs/SSOT.md`](docs/SSOT.md) | Definitions model, generator outputs, machine profiles and toolchain features. |
| [`docs/NVIM.md`](docs/NVIM.md) | Embedded Neovim configuration, shared host profiles and validation. |
| [`docs/NVIM-AUDIT.md`](docs/NVIM-AUDIT.md) | Full Neovim configuration audit: metrics, findings, fixes, plugin modernization candidates and recommendations. |
| [`docs/AI-WORKFLOW.md`](docs/AI-WORKFLOW.md) | Daily AI coding workflow: CodeCompanion, Sidekick CLI, inline completion, MCP servers, keymaps and security. |
| [`docs/NVIM-LANGUAGES.md`](docs/NVIM-LANGUAGES.md) | Language-by-language Neovim LSP and formatting verification matrix, with host prerequisites. |
| [`docs/TERMINALS.md`](docs/TERMINALS.md) | Ghostty and WezTerm configuration ownership and validation. |
| [`docs/GHOSTTY-AUDIT.md`](docs/GHOSTTY-AUDIT.md) | Ghostty 1.4.0 audit, scorecard and remediation checklist. |
| [`docs/WEZTERM-AUDIT.md`](docs/WEZTERM-AUDIT.md) | WezTerm audit, scorecard and remediation checklist. |
| [`docs/TMUX-AUDIT.md`](docs/TMUX-AUDIT.md) | Tmux 3.8 audit, scorecard and remediation checklist. |
| [`docs/ORBSTACK-AUDIT.md`](docs/ORBSTACK-AUDIT.md) | OrbStack 2.2.5 audit, scorecard and settings. |
| [`docs/BAT-AUDIT.md`](docs/BAT-AUDIT.md) | bat 0.27 audit, scorecard and theme inventory. |
| [`docs/BTOP-AUDIT.md`](docs/BTOP-AUDIT.md) | btop 1.4.8 audit, scorecard and theme inventory. |
| [`docs/NANO-AUDIT.md`](docs/NANO-AUDIT.md) | GNU nano 9.4 audit, scorecard and syntax inventory. |
| [`docs/STARSHIP-NERD-AUDIT.md`](docs/STARSHIP-NERD-AUDIT.md) | Starship nerd theme audit, scorecard (9.6/10) and module inventory. |
| [`docs/HERDR.md`](docs/HERDR.md) | Herdr installation, configuration and shell/agent integration. |
| [`docs/GWQ.md`](docs/GWQ.md) | gwq worktree configuration, shell integration and workflows. |
| [`docs/STARSHIP.md`](docs/STARSHIP.md) | Starship theme resolver, theme contract, privacy and render checks. |
| [`docs/AUDIT.md`](docs/AUDIT.md) | Security, structure, performance and validation audit. |
| [`docs/HYGIENE.md`](docs/HYGIENE.md) | Legacy dotfiles state inventory and cleanup procedure (audit M5). |
| [`docs/CONFIG-INVENTORY.md`](docs/CONFIG-INVENTORY.md) | Unmanaged personal configuration and migration checklist. |
| [`docs/MIGRATION.md`](docs/MIGRATION.md) | Historical v1/v2-to-v3 cutover procedure. |
| [`docs/PACKAGE-OWNERSHIP.md`](docs/PACKAGE-OWNERSHIP.md) | Ownership rules for mise, Homebrew, Linux packages, uv, Ruby and Nix devShells. |
| [`docs/BACKUP.md`](docs/BACKUP.md) | Backup v2: declarative AI datasets, pCloud via rclone, age/YubiKey + recovery key, GFS retention, scheduling and restore. |
| [`docs/AI-BACKUP.md`](docs/AI-BACKUP.md) | Scope, encryption, operation and restore procedure for AI memory. |
| [`docs/AI-REVIEW.md`](docs/AI-REVIEW.md) | Privacy review inventory for the AI configuration outside v3 (audit H6). |
| [`docs/LOCAL-BACKUP.md`](docs/LOCAL-BACKUP.md) | Encrypted backup and restore drill for the machine-local `local/` overrides. |
| [`docs/LOCAL-OVERRIDES.md`](docs/LOCAL-OVERRIDES.md) | Single source of truth for machine-local overrides (`~/dev/src/github.com/ca971/dotfiles/local`). |
| [`docs/LOCAL-OVERRIDES-AUDIT.md`](docs/LOCAL-OVERRIDES-AUDIT.md) | Local overrides SSOT audit and scorecard (9.6/10). |
| [`MEMORY.md`](MEMORY.md) | Curated handoff memory, chronology and operating context for future AI collaborators (also available at the legacy symlink `docs/AI-MEMORY.md`). |
| [`compat/README.md`](compat/README.md) | Provenance and maintenance of the frozen v1 theme assets. |
| [`AGENTS.md`](AGENTS.md) | Maintainer and agent operating rules. |
| [`docs/gitconfig.local.example`](docs/gitconfig.local.example) | Template for the Git identity now stored in an age-encrypted chezmoi source. |

## License

[MIT](LICENSE) © ca971.
