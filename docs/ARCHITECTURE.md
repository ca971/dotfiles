<!--
@file        docs/ARCHITECTURE.md
@description Design goals, module boundaries, and key decisions of the
              dotfiles v3 architecture.
@author      ca971
@license     MIT
@since       2026-12-17
@see         README.md
-->

# Architecture

## Goal

Reconstruct a personal workstation from a clean machine with as little custom
code as possible. The repository owns source configuration and the deployment
logic only; it does not own runtime state or secrets.

## Decisions

1. **chezmoi owns file deployment.** Templates, per-host data, diff/apply and
   secret references are delegated to chezmoi rather than a custom link engine.
   The source root is `home/` via `.chezmoiroot`.
2. **mise owns tool versions.** Repository tooling is pinned in `.mise.toml`.
   System packages will be added per platform without creating a second
   version manager for the same tool.
3. **just is the only task interface.** CI calls the same recipes as a human.
4. **zsh is first-class.** Data-only configuration may be generated for other
   shells later, but shell logic stays native.
5. **State stays outside the repository.** Histories, logs, caches and
   application state live under XDG state/data/cache directories.
6. **Secrets are external.** No vault or secret material is stored in Git.
7. **Tests are isolated.** They use temporary `HOME` and XDG directories and
   do not touch the live environment.
8. **Workstation package state is snapshotted.** Homebrew formulae/casks,
   Mac App Store apps, VS Code extensions, Debian/Fedora/Arch packages,
   Flatpak app IDs and uv tools live in `manifests/`. Tagged package sources
   under `manifests/sources/` select entries per machine profile;
   `scripts/install-system-packages.sh` handles system packages,
   `scripts/install-flatpak-apps.sh` handles Linux GUI apps and
   `scripts/install-uv-tools.sh` handles uv tools.
9. **Shell data, machine profiles and features are typed SSOT.**
   `definitions/*.toml` feed a dependency-free Python generator that emits zsh
   fragments, the mise profile, the active uv list, the active system
   package/cask manifests and the Flatpak app list. Generated files are
   tracked and checked for drift in CI.
10. **OS prerequisites are bootstrapped.** `scripts/install-prerequisites.sh`
    installs Xcode CLT, Homebrew, git, curl and mise on macOS, and git, curl,
    TLS certificates, build tooling and mise with apt/dnf/pacman on Linux.
    `install.sh` uses it before cloning; `bootstrap.sh` uses the local copy when
    the repository is already present. Perl is part of the global mise toolchain
    and is installed before Erlang source builds.
11. **Package ownership is explicit.** mise, Homebrew, the Linux package
    managers, Flatpak, uv, RubyGems and the optional Nix layer have separate documented
    responsibilities; see `docs/PACKAGE-OWNERSHIP.md`. Nix is limited to
    `devShells`, is installed by bootstrap for the workstation profile and is not a
    workstation package manager; on macOS bootstrap also configures the Nix
    `trusted-users` list for the invoking user. Hermes Agent is a documented exception:
    it is not in mise, so bootstrap runs its pinned upstream installer when the
    `ai` feature is active. pCloud Desktop is another documented exception
    because it has no maintained official Homebrew cask; bootstrap installs
    its pinned, signed package on macOS for the workstation profile.
12. **Rare tool integrations are lazy.** `home/dot_config/zsh/lazy-tools.zsh`
    skips rare tool files at startup and loads them on first use through a zsh
    `command_not_found_handler`; the active terminal integration stays eager
    for its hooks and environment.
13. **PATH is normalized after integrations.** zsh, Bash, Fish, Nushell and PowerShell
    rebuild PATH from the generated `definitions/path.toml` candidates in a
    stable order, drop duplicates/missing entries and keep mise on shims.
    Login non-interactive shells rebuild too; the root cleaner also drops
    world-writable entries. `pathshow` exposes a readable view and an audit
    exit code.
14. **Git hooks have one source and one active path.** The canonical source in
    `home/dot_config/git/hooks/` is deployed to `~/.config/git/hooks/`;
    global `core.hooksPath` makes every existing or new repository use it.
    Per-repository hook copies and `init.templateDir` are not maintained.
    `git hooks --check` reports drift, local overrides and inactive copies.
    See `docs/GIT-HOOKS.md`.
15. **Global Git configuration is modular and symmetric.** `~/.gitconfig` is
    only an include root; signing, core/workflow, UI, services, maintenance
    and aliases live in `home/dot_config/git/config.d/`. Identity stays
    private and is loaded once. Policy avoids contradictory pull settings,
    uses `push.default=simple` and requires `user.useConfigOnly`. Destructive
    aliases go through explicit confirmation (`git-confirm`). See
    `docs/GIT-CONFIG.md`.
16. **SSH agent ownership is platform-native.** macOS uses the launchd
    `com.openssh.ssh-agent` and login shells never start another agent.
    `git signing-load` loads the signing key with a configurable TTL from the
    Keychain; Linux retains one validated state-file fallback. Agent checks
    are in `git signing-doctor --agent`. See `docs/SSH-AGENT.md`.
17. **Package manifests re-apply themselves through chezmoi `run_onchange`.**
    `home/run_onchange_install-packages.sh.tmpl` embeds the sha256 of every
    package manifest: when one changes, the next `chezmoi apply` / `just apply`
    re-runs `install-system-packages.sh`, `install-flatpak-apps.sh` and
    `install-uv-tools.sh`. `bootstrap.sh` sets `DOTFILES_BOOTSTRAP=1` because
    it runs those installers itself; the test harness applies with
    `--exclude scripts`.

## Layout

```text
.
├── .github/workflows/    CI
├── bin/                  repository utilities (ollama-sync, AI backup)
├── compat/               frozen v1 theme assets
├── definitions/          aliases, env and profile SSOT
├── home/                 chezmoi source root
├── manifests/            macOS, Linux and uv package snapshots
├── scripts/              package, prerequisite and maintenance helpers
├── themes/               Starship theme files and shared resolver
├── tests/                bats tests
├── AGENTS.md             agent and contributor contract
├── bootstrap.sh          bootstrap entry point
├── install.sh            first-install entry point
├── justfile              task interface
└── .mise.toml            repository toolchain
```

## Non-goals for the foundation

- no custom file-deployment engine;
- no duplicate global package ownership across Nix, mise and Homebrew;
- no live symlink cutover before a clean-room bootstrap passes;
- no 1,000-line README before the system exists.

## Milestones

1. Foundation: bootstrap, chezmoi apply, lint, tests and CI.
2. Minimal profile: zsh, git, ssh, editor and tmux.
3. Typed SSOT for aliases/environment and profiles.
4. Tool modules and AI configuration.
5. Clean-room validation on Linux and macOS, then controlled cutover.
