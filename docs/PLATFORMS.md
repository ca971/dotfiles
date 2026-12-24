<!--
@file        docs/PLATFORMS.md
@description Supported platforms, their package managers, manifests and CI
              coverage.
@author      ca971
@license     MIT
@since       2026-12-23
@see         README.md, docs/ARCHITECTURE.md
-->

# Supported platforms

The dotfiles target macOS and Linux first, with BSD support added in
December 2026. Windows is supported through WSL (the Linux path) and a
native PowerShell track is being added.

| Platform | Status | Package manager | Manifest | CI |
| --- | --- | --- | --- | --- |
| macOS | Full | Homebrew / mas / VS Code | `Brewfile*` | `macos.yml`, `macos-cleanroom.yml` |
| Linux (Debian/Ubuntu, Fedora, Arch) | Full | apt, dnf, pacman, Flatpak | `debian/fedora/arch-packages.txt`, `flatpak-apps.active.txt` | `ci.yml`, `linux-cleanroom.yml` |
| WSL | Full (Linux path) | apt (distribution) | `debian-packages.txt` | same as Linux |
| FreeBSD | Supported | pkg | `freebsd-packages.txt` | `bsd.yml` |
| OpenBSD | Supported | pkg_add | `openbsd-packages.txt` | `bsd.yml` |
| NetBSD | Supported | pkgin (pkgsrc) | `netbsd-packages.txt` | `bsd.yml` |
| Windows (native) | Supported (first increment) | winget | `winget-packages.txt` | `windows.yml` |

## BSD

What is wired for FreeBSD, OpenBSD and NetBSD:

- zsh platform detection (`ZSH_PLATFORM` = `freebsd` | `openbsd` | `netbsd`,
  `ZSH_DISTRO` mirrors it) and package-manager detection (`pkg`, `pkg_add`,
  `pkgin`);
- platform modules in `home/dot_config/zsh/platform/{freebsd,openbsd,netbsd}.zsh`
  with package aliases and clipboard wiring;
- profile-tagged manifests in `manifests/sources/` and the generated
  `manifests/*-packages.txt`;
- installer branches: `install.sh` accepts the three kernels,
  `scripts/install-prerequisites.sh` installs git/curl/mise via the native
  package manager (sudo or doas), and `scripts/install-system-packages.sh`
  installs the manifest with `pkg install`, `pkg_add -I` or `pkgin install`;
- Nix, Flatpak, pCloud and the macOS phases skip themselves on BSD;
- `just check` syntax/Bats coverage plus a `BSD` workflow that runs the
  checks in FreeBSD, OpenBSD and NetBSD virtual machines
  (`scripts/bsd-ci-check.sh`).

### Full bootstrap status

The BSD VMs run the syntax/detection/Bats checks and install the real manifest.
A full `bootstrap.sh` clean-room is still blocked by upstream gaps:

- `mise lock` has no BSD platforms (linux, macos, windows and android only);
- most pinned tools publish no BSD assets — gwq, nushell, shellcheck, shfmt,
  stylua, neovim, gitleaks, herdr, just, powershell. The FreeBSD attempt
  installed 2 of 13 tools;
- OpenBSD has no mise package, so the prerequisites fail there;
- NetBSD lacks `just` and `gitleaks`; FreeBSD's shellcheck package is
  `hs-ShellCheck`;
- after `chezmoi apply` the global mise config (`locked = true`, 116 tools)
  auto-installs on `mise exec`; BSD needs `MISE_AUTO_INSTALL=0`,
  `MISE_LOCKFILE=0` and `MISE_LOCKED=0`, and `lock-check` must be skipped.

What was tried (PR #66, closed): pkg-provided tools (hs-ShellCheck, shfmt,
stylua, neovim, nushell, just, gitleaks) plus tolerant mise installs on
FreeBSD only. The FreeBSD bootstrap reaches `just doctor`, then fails on
`mise exec -- python` (auto-install of the 116-tool global config).

The BSD support therefore covers the zsh config, manifests and installers, not
the mise toolchain.

### mise on BSD

`mise` is packaged on FreeBSD (`sysutils/mise`) and NetBSD (`devel/mise` in
pkgsrc). OpenBSD has no official package: install it from ports or build it
with Cargo. The prerequisite installer tries the native package manager and
fails with a clear message when mise is still unavailable.

### Not available on BSD

- Homebrew, Mac App Store, pCloud Desktop and Nix installation (Nix skips
  itself on BSD).
- Flatpak (Linux-only; the installer skips it).

## Windows

- **WSL**: the Linux path already applies; set `DOTFILES_DIR` normally.
  `wsl.yml` validates the real WSL path on `windows-latest` (Ubuntu in WSL):
  `/proc/version` signature, zsh platform detection → `wsl`, platform module
  load (`scripts/wsl-ci-check.sh`).
- **Native Windows**: run `pwsh -File install.ps1` — it installs Git, mise and
  chezmoi with winget, applies the chezmoi source and installs
  `manifests/winget-packages.txt` (generated from
  `manifests/sources/winget-packages.txt`, tagged by profile). `-SkipPackages`
  skips the winget phase.
- The PowerShell profile is loaded from
  `Documents\PowerShell\Microsoft.PowerShell_profile.ps1` (a small Windows-only
  loader sets `HOME`/`XDG_CONFIG_HOME` defaults and dot-sources the shared
  `~/.config/powershell/Microsoft.PowerShell_profile.ps1`; the loader is
  excluded on other platforms by `home/.chezmoiignore`).
- `windows.yml` runs `scripts/windows-ci-check.ps1` on `windows-latest`
  (PowerShell parsing, winget manifest, loader wiring, loader functional
  test) plus a **clean-room job** that runs `install.ps1` in a disposable
  profile and then loads the full PowerShell profile through `$PROFILE`
  (Documents loader → shared profile); the same checks are in
  `tests/windows.bats` for the normal Bats run.
- `mise.lock` carries windows-x64 entries, so `mise install --locked` works on
  Windows; `install.ps1` installs only the tools that have a windows-x64
  lock entry (fish, tmux and bats are POSIX-only).
- The POSIX zsh/bash tooling is not part of the native Windows path.
