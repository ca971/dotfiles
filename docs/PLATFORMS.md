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
| WSL | Full (Linux path) | apt (distribution) | `debian-packages.txt` | `wsl.yml` (full check + startup budget) |
| FreeBSD | Supported (pkg-only bootstrap) | pkg | `freebsd-packages.txt` | `bsd.yml` |
| OpenBSD | Supported (manifest + doctor; full bootstrap pending) | pkg_add | `openbsd-packages.txt` | `bsd.yml` |
| NetBSD | Supported (manifest + doctor; full bootstrap pending) | pkgin (pkgsrc) | `netbsd-packages.txt` | `bsd.yml` |
| Windows (native) | Supported (first increment) | winget | `winget-packages.txt` | `windows.yml` |

## Startup budgets

`just startup-zsh` enforces the 150 ms zsh median budget and the tracked
per-platform baseline guard. It runs in the macOS and Linux clean-rooms, on
the ARM64 CI runner, and inside WSL as part of `wsl.yml`; the darwin-arm64
baseline is refreshed to 120.4 ms. Per-platform entries now include
`linux-aarch64` (132.3 ms, measured in CI) and `linux-x86_64-wsl`
(1604.6 ms, measured under CI load; WSL timing is advisory on a busy host).
Neovim startup has its own warm/cold budget in `nvim.yml`.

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

**FreeBSD** runs a pkg-only clean-room bootstrap (PR #71): the manifest
provides chezmoi, python3, hs-ShellCheck, shfmt, stylua, neovim, nushell, just
and gitleaks; mise only installs chezmoi 2.75 and trivy (the two tools with
FreeBSD builds); `bootstrap.sh` skips the mise toolchain installs on BSD and
sets `MISE_AUTO_INSTALL=0`, `MISE_EXEC_AUTO_INSTALL=0`, `MISE_LOCKFILE=0`,
`MISE_LOCKED=0`; `lock-check` is skipped on BSD; `bsd.yml` runs
install-prerequisites → bootstrap → `just doctor`.

Still open for OpenBSD and NetBSD (package audit, OpenBSD 7.7 amd64 index):

- OpenBSD has no mise package, so the prerequisites fail there;
- OpenBSD also lacks `just`, `gitleaks`, `stylua`, `tmux`, `starship` and
  `zoxide`; it does ship chezmoi, neovim, nushell, shellcheck, shfmt,
  python-3.12.9, zsh, fish, bat, fzf and bats;
- NetBSD lacks `just` and `gitleaks` (pkgsrc has stylua);
- `mise lock` has no BSD platforms (linux, macos, windows and android only)
  and most pinned tools publish no BSD assets (gwq, nushell, shellcheck,
  shfmt, stylua, neovim, gitleaks, herdr, just, powershell).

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
  load (`scripts/wsl-ci-check.sh`), then clones the repo inside WSL, installs
  mise and runs the full `just check` end to end.
- **Native Windows**: run `pwsh -File install.ps1` — it installs Git, mise and
  chezmoi with winget, applies the chezmoi source and installs
  `manifests/winget-packages.txt` (generated from
  `manifests/sources/winget-packages.txt`, tagged by profile). `-SkipPackages`
  skips the package phases. `manifests/winget-config.dsc.yaml` (generated from
  the same winget manifest) is a WinGet Configuration (DSC 0.2) file for
  `winget configure manifests/winget-config.dsc.yaml`.
  `manifests/winget.json` is generated from the same source in the
  `winget export`/`import` schema 1.0 (`Id` entries, one inline
  `{ "Id": "…" }` per line, `winget import --import-file
  manifests/winget.json`); winget keeps GUI and system apps (Windows Terminal,
  VS Code, PowerShell, Git, mise, chezmoi, gh, fzf).
  The same phase installs **Scoop** (official installer, when `scoop` is
  missing), then imports `manifests/scoop.json` (generated from
  `manifests/sources/scoop-apps.txt`, tagged by profile; one inline
  `{ "Name": "…", "Source": "main" }` per app). Scoop carries the
  CLI userland in its `main` bucket: starship, zoxide, direnv and atuin
  (the tools the PowerShell profile initialises), plus bat, eza, fd, ripgrep,
  jq, yq, delta, sd, hexyl, ouch, dust, gdu, duf, fastfetch, chafa, bottom,
  procs, btop, trippy, bandwhich, gping, zellij, gitui, lazydocker, k9s,
  kubectx, kubens, helm, kubectl and terraform. The phase also installs the
  PowerShell Gallery modules **PSReadLine, z, PSFzf and Terminal-Icons**
  (`Install-Module -Scope CurrentUser`). The profile imports them when present
  (PSFzf: Ctrl+t provider, Ctrl+r reverse history). `junegunn.fzf` stays in
  the winget manifest because PSFzf needs the fzf binary.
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
