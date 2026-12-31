<!--
@file        manifests/README.md
@description Reference for machine-profile package manifests, their tagged
              sources, generated views, and update procedures.
@author      ca971
@license     MIT
@since       2026-12-17
@see         scripts/install-system-packages.sh
-->

# Package manifests

These manifests reproduce the package state for the active **machine profile**:
`minimal`, `server` or `workstation`. The host profile selects Homebrew
formulae and casks, Mac App Store apps, VS Code extensions, Linux packages and
Linux Flatpak apps. Its toolchain features select mise and uv tools.

Canonical tool ownership and the allowed bootstrap exceptions are defined in
[`docs/PACKAGE-OWNERSHIP.md`](../docs/PACKAGE-OWNERSHIP.md).

## Source and active files

`manifests/sources/` is the single source of truth for system package
selection. Every package entry in a source file must end with a profile tag:

```text
brew "git" # @profiles: minimal server workstation
cask "visual-studio-code" # @profiles: workstation
xclip # @profiles: workstation
org.mozilla.firefox # @profiles: workstation
```

Run `just generate` after editing a source. The generator keeps only entries
tagged for the active host profile and writes the tracked active files at the
root of `manifests/`:

- `sources/Brewfile` -> `Brewfile` — Homebrew taps, formulae and casks.
  Direct entries only; Homebrew resolves transitive dependencies.
- `sources/Brewfile.mas` -> `Brewfile.mas` — Mac App Store apps. Requires
  `mas` and an Apple ID signed into the App Store.
- `sources/Brewfile.vscode` -> `Brewfile.vscode` — VS Code extensions. Requires
  the `code` CLI.
- `sources/debian-packages.txt` -> `debian-packages.txt` — Debian/Ubuntu packages.
- `sources/fedora-packages.txt` -> `fedora-packages.txt` — Fedora packages.
- `sources/arch-packages.txt` -> `arch-packages.txt` — Arch Linux packages.
- `sources/flatpak-apps.txt` -> `flatpak-apps.active.txt` — curated Flathub
  application IDs for the Linux workstation.

The root-level files are generated: do not edit them by hand. Do not add a
`@profiles` suffix to generated files; edit `manifests/sources/` instead. The
generator rejects missing tags, unknown profiles and package entries outside
the tagged syntax.

On `minimal` and `server`, the optional macOS mas/VS Code manifests are
header-only; `scripts/install-system-packages.sh` skips them when they contain
no package entries. `workstation` receives every existing formula and cask.
`minimal` receives the shared CLI/build baseline; `server` adds server SSH and
network diagnostics. On Linux, for example, `openssh-server` is not installed
by `minimal`, and clipboard helpers are workstation-only. Arch's monolithic
`openssh` package remains in every profile.

`flatpak-apps.active.txt` is built from the tagged
`sources/flatpak-apps.txt` source and contains only the host profile's
Flathub application IDs. It is empty for `minimal` and `server`; `workstation`
currently receives the curated Linux GUI set. The native `flatpak` package is
also tagged to `workstation` in the three Linux package sources. macOS casks
are not reused here: Flathub IDs are separate, intentionally curated, and only
for applications absent from the native packages.

`scripts/install-flatpak-apps.sh` adds the Flathub remote with
`flatpak remote-add --if-not-exists --user`, installs each missing application
with `flatpak install --user --noninteractive -y`, and skips IDs already
present with `flatpak info --user`. On non-Linux hosts it exits immediately;
`DOTFILES_SKIP_FLATPAK=1` skips the phase independently. It never needs sudo.

`uv-tools.txt` is a separate, un-tagged source pinning uv tools to exact
versions, except `yt-dlp`, which uses a lower bound so topgrade can upgrade it.
`uv-tools.active.txt` is generated from the selected toolchain features and
is the file read by `scripts/install-uv-tools.sh`. Each line is passed as
arguments to `uv tool install --force`.

`scripts/install-system-packages.sh` installs the active Homebrew/mas/VS Code
manifests on macOS and the active native manifest on Linux. `bootstrap.sh`
runs the system packages, then the Linux Flatpak app layer, before the global
mise toolchain and the uv tools, unless `DOTFILES_SKIP_PACKAGES=1` is set.

pCloud Desktop is not in `Brewfile`: it has no maintained official Homebrew
cask, so its signed upstream package is installed separately on macOS by
`scripts/install-pcloud-desktop.sh`. It is gated to the `workstation` profile.
Nix installation and Nix trust setup are also workstation-only; Hermes Agent is
gated by the `ai` toolchain feature.

Before any manifest is read, `scripts/install-prerequisites.sh` installs the
minimal prerequisites: Xcode CLT, Homebrew, git, curl and mise on macOS, or
git, curl, TLS certificates, build tooling, `sudo` and mise on Linux.

Perl is not in the OS manifests: it is installed by mise (and installed before
Erlang's source build).

## Regenerating

Take a fresh snapshot, split it into the three macOS source manifests by entry
kind, then retag every package line before running `just generate`:

```sh
brew bundle dump --file=/tmp/Brewfile --force
# Split ^(tap|brew|cask) into sources/Brewfile, ^mas into
# sources/Brewfile.mas, and ^vscode into sources/Brewfile.vscode.
uv tool list --show-version-specifiers --show-extras --show-with --show-python
```

`just apps-import-mas --dry-run` previews Mac App Store apps installed with
`mas` that are missing from `manifests/sources/Brewfile.mas`; `--yes` appends
them with the workstation profile tag (then run `just generate`). Amphetamine
(`937984704`) is tracked this way. `comfy` was added explicitly: Comfy Desktop
is installed but Homebrew no longer reports it as an installed cask, so
`brew bundle dump` omits it.
The old `comfyui` and `cursor` cask aliases are not kept in the manifest;
their canonical casks are `comfy` and `grok-build-app`.

The Linux package lists are curated per distribution (package names differ);
they cover build dependencies for mise-managed runtimes, shells, tmux,
SSH/GPG, networking and clipboard integration.

Set `DOTFILES_PACKAGE_MANAGER=apt|dnf|pacman` to override package-manager
detection (mainly useful for testing).

`thefuck` is installed with Python 3.11: version 3.32 still imports
`distutils`/`imp`, which Python 3.12 removed. The Python override is kept in
`uv-tools.txt` so a clean install works.

`yt-dlp` is the deliberate exception to exact uv pinning: its manifest entry
uses `>=2026.12.12`, and the topgrade custom step `05 - Update yt-dlp` runs
`uv tool upgrade yt-dlp` to fetch newly published releases.

## uv lockfile and bun global tools

`pyproject.toml` mirrors the uv tool list (same versions, `thefuck` and
`yt-dlp` without their CLI-only options) and `uv.lock` is the resolution of
that project, including every transitive dependency. Run `uv lock` after
changing a version in both `manifests/uv-tools.txt` and `pyproject.toml`;
`just lock-check` runs `uv lock --check` and fails when the two drift. The
lockfile records the resolved graph; `scripts/install-uv-tools.sh` still
installs from `uv-tools.active.txt` with `uv tool install`.

Bun global tools are tracked in `manifests/bun/package.json` (the eight
packages installed with `bun add -g`, including the Cloudflare CLI `cf`) and
`manifests/bun/bun.lock`.
`scripts/install-bun-tools.sh` copies both files into
`$BUN_INSTALL/install/global` (default `~/.bun/install/global`) and runs
`bun add --global --frozen-lockfile` with the pinned ranges, which links the
binaries into `$BUN_INSTALL/bin`. `just bun-tools` runs it; `bootstrap.sh`
does too after the uv tools. To update a package, run
`bun add -g <package>@<version>` and copy the regenerated `package.json` and
`bun.lock` back into `manifests/bun/`.
