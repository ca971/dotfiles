<!--
@file        README.md
@description Overview of dotfiles v3: structure, installation, daily
              commands, and safety rules.
@author      ca971
@license     MIT
@since       2026-12-17
@see         docs/ARCHITECTURE.md, docs/MIGRATION.md
-->

<!--
@file        README.md
@description Overview of dotfiles v3: structure, installation, daily
              commands, and safety rules.
@author      ca971
@license     MIT
@since       2026-12-17
@see         docs/ARCHITECTURE.md, docs/MIGRATION.md
-->

# dotfiles

My personal workstation, rebuilt from scratch. This is the v3 repository.

> Status: active v3 workstation configuration. The v1 and v2 repositories are
> archived references and must not be modified.

## Stack

- [chezmoi](https://www.chezmoi.io/) deploys the files from `home/`.
- [mise](https://mise.jdx.dev/) pins the tools used by this repository.
- `home/dot_config/mise/` owns the global workstation toolchain; the
  repository `.mise.toml` only owns the tools needed to develop and test this
  repository.
- Perl 5.44 is installed by mise before Erlang source builds, so the bootstrap
  does not depend on a distribution Perl package.
- [just](https://just.systems/) is the single task interface.
- zsh is the primary interactive shell. Bash is used for portable scripts.
- ShellCheck, shfmt and bats provide local validation. GitHub Actions runs
  the same checks on Linux and macOS for every push/PR; the macOS workflow
  also runs weekly. The manual `macOS clean-room` workflow runs
  `install.sh` in an isolated home on a hosted macOS runner with either
  `smoke` (`DOTFILES_SKIP_PACKAGES=1`) or `full` mode. The scheduled/manual
  `Linux clean-room` workflow runs the root `install.sh` one-liner and the full
  bootstrap in fresh Debian, Fedora and Arch containers.

## Included configuration

The current configuration includes:

- zsh configuration and XDG setup;
- core zsh modules (platform, options, history, completion, keybindings,
  security, performance), platform/distro modules, login/logout hooks,
  PATH setup, and gitignored `local.zsh`/`secrets.zsh` overrides;
- Bash, Fish and Nushell configurations backed by the v1-compatible
  `shells/` tree;
- zinit plugins from `definitions/plugins.toml`, plus conditional plugins and
  custom hooks in `plugins-extra.zsh`;
- v1-generated aliases for Bash/Fish/Nushell and color/icon/highlight data for
  zsh under `generated/`;
- typed shell SSOT: `definitions/aliases.toml` and `definitions/env.toml`
  generate the zsh alias and environment fragments;
- v1 tool integrations and custom functions under `tools/` and `functions/`
  (direnv, zoxide, fzf, atuin, starship, thefuck); their legacy config
  auto-setup hooks are disabled because chezmoi manages configs;
- Starship themes under `themes/`;
- Atuin configuration and Catppuccin theme under `home/dot_config/atuin/`;
- yt-dlp configuration and bgutil plugin under `home/dot_config/yt-dlp/`;
- topgrade, Nix flake, Ruby/Bundler, Colima and `.hushlogin` configuration;
- uv configuration and GPG `gpg.conf`/`gpg-agent.conf` under
  `$XDG_DATA_HOME/gnupg`;
- FZF color themes and dynamic Starship selector under `home/themes/`;
- repository utilities under `bin/` (including `ollama-sync.py`);
- Git configuration, hooks, ignore/attributes, commit template and cheatsheet
  helper;
- SSH configuration fragments and allowed signers;
- tmux configuration, tpm configuration, scripts, templates and docs;
- Homebrew, Mac App Store, VS Code, Debian/Fedora/Arch and uv package manifests
  under `manifests/`;
- machine profiles (`minimal`, `dev`, `devops`, `data`, `server`, `full`, `ai`)
  under `definitions/profiles.toml`, with `full` active by default.

`bin/ollama-sync.py` synchronizes the pinned and trending Ollama models:

```sh
python3 ~/dotfiles/bin/ollama-sync.py --dry-run
```

Private identity files are deliberately not in this repository:

- `~/.config/git/local.gitconfig` (and `work.gitconfig`) for identity and
  signing keys; see `docs/gitconfig.local.example`;
- SSH private keys under `~/.ssh/` and host-specific config fragments.

AI tool configuration is not part of v3 yet. The shared agent/memory files and
20 MB of generated skills remain in the v2 archive, and the `~/.codex`,
`~/.hermes` and `~/.claude.old` links still point there. They contain personal
memory and generated content, so they are not imported into this public
repository without a dedicated privacy review.

## Quick start

A bare machine needs network access, `curl`, and an admin account (`root` or
`sudo` on Linux). On a fresh macOS machine the installer requests the Xcode
Command Line Tools, installs Homebrew, `git`, `curl` and `mise`; on Debian,
Fedora or Arch it installs `git`, `curl`, TLS certificates, build tooling
(`build-essential`, `gcc`/`g++`/`make` or `base-devel`), `sudo` and `mise`.
macOS may open a dialog for Xcode CLT or Homebrew and ask for the admin password.

```sh
curl -fsSL https://raw.githubusercontent.com/ca971/dotfiles/main/install.sh | bash
```

`install.sh` fetches the shared prerequisite installer, clones into `~/dotfiles`
and hands off to `bootstrap.sh`. When using a fork or mirror, set
`DOTFILES_RAW_BASE` to its raw content URL.

If the repository is already cloned, `bootstrap.sh` runs the same prerequisite
installer locally for any missing tool, then installs the repository toolchain,
applies the chezmoi source, installs the full system package set, installs the
global mise toolchain and installs the uv tools:

```sh
git clone git@github.com:ca971/dotfiles.git ~/dotfiles
cd ~/dotfiles
sh bootstrap.sh
```

Mac App Store apps and VS Code extensions are skipped with a warning when
`mas` is not signed in or the `code` CLI is unavailable.

On Linux, the system package manager is detected automatically: Debian/Ubuntu
uses apt, Fedora uses dnf and Arch uses pacman. GUI casks, Mac App Store apps
and VS Code extensions are macOS-only.

Set `DOTFILES_SKIP_PACKAGES=1` to skip the full system package manifests and the
uv tools. OS prerequisites are still installed so a fresh machine can reach the
later bootstrap stages.
`just packages` re-runs the system/uv manifest installers without repeating
the whole bootstrap.

## Day-to-day commands

```sh
just plan      # show what chezmoi would change
just apply     # apply the managed files
just doctor    # verify the managed state
just check     # run lint and tests
just test      # run the bats test suite
just lint      # run ShellCheck and shfmt
just generate  # regenerate zsh fragments and the mise profile
```

Profiles narrow mise-managed tools and uv tools; Homebrew/Linux package
manifests remain full and platform-specific. See [docs/SSOT.md](docs/SSOT.md).

## Safety rules

- The repository contains configuration, never secrets or machine state.
- Runtime state belongs in XDG state/data/cache directories, not here.
- The global mise configuration is the one in `home/dot_config/mise/`; do not
  hand-edit the deployed copy under `~/.config/mise`.
- Do not symlink whole configuration directories for applications that write
  their own state into them.
- Tests run against a temporary `HOME` and must never modify the live home.
- Edit `definitions/*.toml`, never the generated files under
  `home/dot_config/zsh/generated/` or `home/dot_config/mise/conf.d/10-profile.toml`.
- `local/local.env` is machine-specific, gitignored and not part of the
  repository.
- The v1 and v2 trees are reference material; they are not modified by v3
  work.

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the design decisions and
[AGENTS.md](AGENTS.md) for the contribution rules. The current review and
migration backlog are tracked in [docs/AUDIT.md](docs/AUDIT.md) and
[docs/CONFIG-INVENTORY.md](docs/CONFIG-INVENTORY.md).
