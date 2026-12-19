<!--
@file        manifests/README.md
@description Reference for package-manifest roles, generation, and update
              procedures.
@author      ca971
@license     MIT
@since       2026-12-17
@see         scripts/install-system-packages.sh
-->

# Package manifests

These files reproduce the current workstation's package state.

Canonical tool ownership and the allowed bootstrap exceptions are defined in
[`docs/PACKAGE-OWNERSHIP.md`](../docs/PACKAGE-OWNERSHIP.md). Profiles select
mise and uv tools only; they do not filter these system manifests.

pCloud Desktop is not in `Brewfile`: it has no maintained official Homebrew
cask, so its signed upstream package is installed separately on macOS by
`scripts/install-pcloud-desktop.sh`.

- `Brewfile` — Homebrew taps, formulae and casks. Direct entries only;
  Homebrew resolves transitive dependencies.
- `Brewfile.mas` — Mac App Store apps. Requires `mas` and an Apple ID
  signed into the App Store.
- `Brewfile.vscode` — VS Code extensions. Requires the `code` CLI.
- `uv-tools.txt` — uv tools pinned to exact versions, except `yt-dlp`, which
  uses a lower bound so topgrade can upgrade it. Each line is passed as
  arguments to `uv tool install --force`.
- `uv-tools.active.txt` — generated, profile-filtered view of `uv-tools.txt`;
  the installer uses this file.
- `debian-packages.txt` — Debian/Ubuntu packages.
- `fedora-packages.txt` — Fedora packages.
- `arch-packages.txt` — Arch Linux packages.

`scripts/install-system-packages.sh` installs the Homebrew/mas/VS Code manifests
on macOS and the native package manifest on Linux. `scripts/install-uv-tools.sh`
installs the uv tools. `bootstrap.sh` runs the system packages before the global
mise toolchain and the uv tools after it, unless `DOTFILES_SKIP_PACKAGES=1`
is set.

Before any manifest is read, `scripts/install-prerequisites.sh` installs the
minimal prerequisites: Xcode CLT, Homebrew, git, curl and mise on macOS, or
git, curl, TLS certificates, build tooling, `sudo` and mise on Linux. The full
manifest installers then add the workstation package set.

Perl is not in the OS manifests: it is installed by mise (and installed before
Erlang's source build).

## Regenerating

```sh
brew bundle dump --file=/tmp/Brewfile --force
# Split ^(tap|brew|cask) into Brewfile, ^mas into Brewfile.mas,
# and ^vscode into Brewfile.vscode.
uv tool list --show-version-specifiers --show-extras --show-with --show-python
```

`comfy` was added explicitly: Comfy Desktop is installed but Homebrew no
longer reports it as an installed cask, so `brew bundle dump` omits it.
The old `comfyui` and `cursor` cask aliases are not kept in the manifest;
their canonical casks are `comfy` and `grok-build-app`.

The Linux package lists are curated per distribution (packages names differ);
they cover build dependencies for mise-managed runtimes, shells, tmux, SSH/GPG
and clipboard integration.

Set `DOTFILES_PACKAGE_MANAGER=apt|dnf|pacman` to override package-manager
detection (mainly useful for testing).

`thefuck` is installed with Python 3.11: version 3.32 still imports
`distutils`/`imp`, which Python 3.12 removed. The Python override is kept in
`uv-tools.txt` so a clean install works.

`yt-dlp` is the deliberate exception to exact uv pinning: its manifest entry
uses `>=2026.12.12`, and the topgrade custom step `05 - Update yt-dlp` runs
`uv tool upgrade yt-dlp` to fetch newly published releases.
