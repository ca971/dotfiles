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
| Windows (native) | In progress | winget / scoop | — | — |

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
- **Native Windows**: PowerShell profile, winget/scoop manifests and a
  `install.ps1` bootstrap are being added. The POSIX zsh/bash tooling is not
  part of the native Windows path.
