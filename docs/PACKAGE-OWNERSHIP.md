<!--
@file        docs/PACKAGE-OWNERSHIP.md
@description Ownership rules for toolchains, system packages, Nix, uv, and
              Ruby dependencies.
@author      ca971
@license     MIT
@since       2026-12-18
@see         docs/ARCHITECTURE.md, docs/SSOT.md, README.md
-->

# Package ownership

This repository has several package surfaces on purpose, but each surface owns
one layer. The goal is to avoid two managers silently installing different
versions of the same workstation tool.

| Layer | Owner | Source | Scope |
| --- | --- | --- | --- |
| Repository toolchain | `mise` | `.mise.toml`, `mise.lock` | Tools needed to generate, lint, test and validate this repository. |
| Global CLI/runtimes | `mise` | `home/dot_config/mise/` | Version-managed shells, CLIs and language runtimes used interactively. |
| macOS applications | Homebrew, `mas`, VS Code | `manifests/Brewfile*` | GUI applications, system libraries and extensions that mise does not own. |
| Linux system packages | apt, dnf, pacman | `manifests/*-packages.txt` | OS prerequisites, compilers, TLS tooling and packages available from the distribution. |
| Python CLI tools | `uv` | `manifests/uv-tools.txt` → `uv-tools.active.txt` | Python applications installed as isolated tools. |
| Ruby gems | Bundler and RubyGems | `.bundle/config`, `.gemrc`, `.default-gems` | Ruby application dependencies and user-level gems. |
| Nix | Nix | `home/dot_config/nix/`, `flake.lock` | Optional development shells, package sets and project templates. |
| Workstation files | `chezmoi` | `home/` | Configuration sources, templates and private file deployment. |

## Boundaries

- **mise owns versions.** A CLI/runtime that mise can install and lock should
  not be added to the workstation's Homebrew or Linux manifest as well.
- **Homebrew owns macOS-only and GUI packages.** Homebrew remains useful for
  casks, system libraries and tools without a usable mise recipe. The Mac App
  Store and VS Code extension manifests are separate app-store surfaces.
- **Distribution managers own OS packages.** Linux manifests are the fallback
  for build dependencies and system utilities; they are not a second version
  manager for mise-managed runtimes.
- **Profiles are filters, not install manifests.** `definitions/profiles.toml`
  narrows the mise and uv tool lists. System package manifests remain complete
  and platform-specific, including for the `minimal` profile.
- **Nix is optional.** Nix is not invoked by `install.sh` or `bootstrap.sh` and
  does not own global system state. It exists for reproducible development
  shells and project templates. Its inputs are pinned by the checked-in
  `flake.lock`; update that lock deliberately.
- **Never duplicate a tool without a decision.** If a package must exist in
  two managers, document why in the relevant manifest and keep one manager
  responsible for versions.

## Review checklist

Before adding a package:

1. Decide which row of the ownership table should own it.
2. Check whether the same tool is already managed by mise, Homebrew, a system
   manifest, uv, or Nix.
3. Prefer the version-managed owner when the tool is a CLI or runtime.
4. Regenerate `manifests/uv-tools.active.txt` with `just generate` when a uv
   manifest changes.
5. Run `just check` and, when system state is affected, `just plan` before
   `just apply`.
