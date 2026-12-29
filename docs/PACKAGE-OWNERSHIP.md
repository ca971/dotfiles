<!--
@file        docs/PACKAGE-OWNERSHIP.md
@description Ownership rules for mise, Homebrew, Linux packages, uv, Ruby
              dependencies, Nix devShells and chezmoi.
@author      ca971
@license     MIT
@since       2026-12-18
@see         docs/ARCHITECTURE.md, docs/SSOT.md, manifests/README.md, README.md
-->

# Package ownership

> **Canonical rule.** `mise` owns versioned CLI tools and language runtimes;
> Homebrew owns macOS GUI applications and macOS system utilities/libraries;
> `apt`/`dnf`/`pacman` own Linux system packages; `uv` owns isolated Python CLI
> applications; Flatpak owns Linux desktop applications; Nix is limited to
> development shells (`devShells`). RubyGems and
> Bundler own Ruby application gems, and `chezmoi` owns workstation files.

The Nix runtime itself is installed by bootstrap only for the `workstation` profile;
it is the host for devShells, not a package manager for workstation tools.

Hermes Agent is not available in mise. Its upstream Python installer owns its
checkout, interpreter and product build, so bootstrap runs that pinned installer
only when the `ai` toolchain feature is active.

The Hermes desktop companion, like the OpenCode and DeepSeek Harness desktop
apps, is a macOS GUI application and is therefore Homebrew-owned in
`manifests/Brewfile`.

pCloud Desktop has no maintained official Homebrew cask. Its signed upstream
package is pinned by version and SHA-256 and installed by
`scripts/install-pcloud-desktop.sh` on macOS for the workstation profile; this is a documented GUI
exception.

On Linux, Flatpak is the dedicated application layer for GUI applications
that are absent from the distribution manifests. `flatpak` itself is a
workstation-only native package; application IDs are installed per user from
Flathub. Drivers, system libraries, terminals, input methods and other deeply
integrated components remain native.

Platform managers also install a small bootstrap baseline before mise can
run: `git`, `curl`, TLS certificates, compilers and build tools, OpenSSL,
readline, SQLite, XZ, Zlib, and SSH/GPG basics. Those copies are prerequisites,
not a second version owner. A tool named in a toolchain feature is a selector
for mise/uv, not an ownership claim.

## Surface ownership

| Layer | Owner | Source | Scope |
| --- | --- | --- | --- |
| Repository toolchain | `mise` | `.mise.toml`, `mise.lock` | Tools needed to generate, lint, test and validate this repository. |
| Global CLI/runtimes | `mise` | `home/dot_config/mise/conf.d/20-tools.toml`, `mise.lock` | Version-managed shells, CLIs and language runtimes used interactively. |
| Hermes Agent | Official Hermes installer (pinned) | `scripts/install-hermes-agent.sh` | Not a mise package; upstream-managed Python checkout and environment, gated by the `ai` feature. |
| pCloud Desktop | Official pCloud pkg (pinned) | `scripts/install-pcloud-desktop.sh` | No official Homebrew cask; macOS GUI exception installed for the workstation profile. |
| macOS GUI and system | Homebrew, `mas`, VS Code | `manifests/Brewfile*` | macOS GUI applications, system libraries and utilities, App Store apps and editor extensions. |
| Linux system | apt, dnf, pacman | `manifests/*-packages.txt` | OS prerequisites, compilers, TLS tooling and packages available from the distribution. |
| Linux GUI applications | Flatpak (Flathub) | `manifests/sources/flatpak-apps.txt` → `flatpak-apps.active.txt` | Per-user desktop apps for the workstation profile only; not a replacement for native system packages. |
| Python CLI tools | `uv` | `manifests/uv-tools.txt` → `uv-tools.active.txt`, `pyproject.toml` + `uv.lock` | Isolated Python applications; uv and the Python runtime themselves come from mise. |
| Bun global CLI tools | `bun` | `manifests/bun/package.json` + `manifests/bun/bun.lock` | Globally installed npm-compatible CLI tools (cf, oxlint, eslint, prisma, typescript, tsx, wrangler, vercel); bun itself comes from mise. |
| Ruby application gems | Bundler and RubyGems | `.bundle/config`, `.gemrc`, `.default-gems` | Ruby application dependencies and user-level gems. |
| Nix | Nix | `home/dot_config/nix/`, `flake.lock`, `scripts/install-nix.sh`, `scripts/install-nix-trust.sh` | Installed only for the `workstation` profile; the flake exposes only `devShells` and no package, template, overlay or system-module outputs. On macOS the invoking user is added to `trusted-users`. |
| Workstation files | `chezmoi` | `home/` | Configuration sources, templates and private file deployment. |

## Per-tool ownership decisions

The table records every tool that has a copy on more than one managing surface
today, plus the two Homebrew duplicates removed by this rule. A tool not listed
has exactly one owner from the table above and must not be added to another.

| Tool | Canonical owner | Secondary copy | Decision |
| --- | --- | --- | --- |
| `python` | `mise` | Homebrew `python@3.11`, `python@3.14` | Homebrew Python copies remain build/system dependencies; the interactive runtime comes from mise. |
| `ruby` | `mise` | Homebrew `ruby` (`link: false`) | The Homebrew copy is an unlinked build dependency; the runtime comes from mise. |
| `rust` | `mise` | Homebrew `rustup` | Homebrew `rustup` is retained as a system/bootstrap tool; the toolchain comes from mise. |
| `tmux` | `mise` | apt/dnf/pacman | The Linux package stays for the base terminal environment and the tmux Bats suite; it is not added to Homebrew. |
| `dive` | `mise` | Homebrew | Removed from `manifests/Brewfile`. |
| `gdu` | `mise` | Homebrew | Removed from `manifests/Brewfile`. |
| `gpg` | Homebrew `gnupg` on macOS; apt/dnf/pacman on Linux | GPG Suite (cask) | Removed from the workstation manifest and PATH in the 2026-12-20 GPG verification model; keep the Homebrew `gnupg` CLI only. |
| `mise` | platform bootstrap | mise profile selector | The manager itself is installed by the bootstrap; it is not a mise-managed tool. |

## Profile scope

`definitions/profiles.toml` defines three host profiles (`minimal`, `server`,
`workstation`) and their additive toolchain features. A host profile selects
the filtered system package/cask manifests from `manifests/sources/` and the
feature set that narrows mise/uv. The `workstation` profile selects every
feature and receives every existing package/cask; `minimal` and `server` get
smaller system manifests. Nix and pCloud Desktop are workstation-only.
Hermes Agent is gated by the `ai` feature. The generated Flatpak app list is
also tagged by host profile and is populated only for `workstation`.

## Boundaries

- **One version owner.** A CLI/runtime that mise can install and lock must not
  be added to a second version manager. The remaining platform copies above
  are documented bootstrap/build exceptions.
- **Homebrew is for macOS.** Homebrew owns GUI apps, macOS system utilities and
  libraries that mise cannot or should not replace. Do not use Homebrew as a
  duplicate CLI toolbox when mise owns the tool.
- **Distribution managers own OS packages.** Linux manifests cover build
  dependencies and system utilities, not a second version manager for
  mise-managed runtimes.
- **Flatpak owns Linux GUI apps.** Use Flathub for GUI applications absent
  from the native manifests; do not add Homebrew Linux casks (unsupported) or
  duplicate system libraries in Flatpak.
- **Homebrew-internal duplicates are packaging decisions.** Products such as
  GPG Suite (cask) and `gnupg` (formula) are both Homebrew-owned; they do not
  add a second manager, but only one CLI implementation should be kept. The
  2026-12-20 GPG model keeps the `gnupg` formula only; GPG Suite is no longer
  provisioned.
- **Nix is not a global package owner.** DevShells are isolated development
  environments and may contain tools by design; their inputs must not be
  promoted into workstation provisioning.
- **Never duplicate without a decision.** If a package must exist on two
  surfaces, record the reason in the table above and keep one owner for the
  version.

## Review checklist

Before adding a package:

1. Decide which surface owns its version and add the tool to the per-tool table
   if it introduces a second copy.
2. Check whether the same tool is already managed by mise, Homebrew, a Linux
   manifest, uv, RubyGems or Nix.
3. Keep Nix changes inside a devShell; do not add flake package, template or
   overlay outputs.
4. Regenerate `manifests/uv-tools.active.txt` with `just generate` when a uv
   manifest changes.
5. Use `just install-nix` to retry the workstation-profile Nix host installation.
6. Use `just install-hermes` to retry the ai-feature-gated Hermes Agent installation.
7. Run `just check` and, when system state is affected, `just plan` before
   `just apply`.
