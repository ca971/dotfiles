# dotfiles

My personal workstation, rebuilt from scratch. This is the v3 repository.

> Status: foundation under construction. It is not the active dotfiles tree
> yet. The v1 and v2 repositories remain archived and must not be modified
> while this repository is being built.

## Stack

- [chezmoi](https://www.chezmoi.io/) deploys the files from `home/`.
- [mise](https://mise.jdx.dev/) pins the tools used by this repository.
- `home/dot_config/mise/` owns the global workstation toolchain; the
  repository `.mise.toml` only owns the tools needed to develop and test this
  repository.
- [just](https://just.systems/) is the single task interface.
- zsh is the primary interactive shell. Bash is used for portable scripts.
- ShellCheck, shfmt and bats provide local validation. GitHub Actions runs
  the same checks on Linux for every push/PR; the separate macOS workflow
  runs weekly or on demand.

## Included profile

The minimal profile currently includes:

- zsh configuration and XDG setup;
- Git configuration, hooks, ignore/attributes and commit template;
- SSH configuration fragments and allowed signers;
- tmux configuration, tpm configuration, scripts, templates and docs.

Private identity files are deliberately not in this repository:

- `~/.config/git/local.gitconfig` (and `work.gitconfig`) for identity and
  signing keys; see `docs/gitconfig.local.example`;
- SSH private keys under `~/.ssh/` and host-specific config fragments.

## Quick start

Prerequisites: `git` and `mise`.

```sh
git clone git@github.com:ca971/dotfiles.git ~/dotfiles-v3
cd ~/dotfiles-v3
sh bootstrap.sh
```

`bootstrap.sh` installs the tools declared in `.mise.toml`, then applies the
chezmoi source into `$HOME`. It is intentionally limited to that job.

The destination path is temporary while the v3 migration is in progress.
The final target is `~/dotfiles`; see [docs/MIGRATION.md](docs/MIGRATION.md).
Do not switch the live symlinks until the migration has been validated.

## Day-to-day commands

```sh
just plan      # show what chezmoi would change
just apply     # apply the managed files
just doctor    # verify the managed state
just check     # run lint and tests
just test      # run the bats test suite
just lint      # run ShellCheck and shfmt
```

## Safety rules

- The repository contains configuration, never secrets or machine state.
- Runtime state belongs in XDG state/data/cache directories, not here.
- The global mise configuration is the one in `home/dot_config/mise/`; do not
  hand-edit the deployed copy under `~/.config/mise`.
- Do not symlink whole configuration directories for applications that write
  their own state into them.
- Tests run against a temporary `HOME` and must never modify the live home.
- The v1 and v2 trees are reference material; they are not modified by v3
  work.

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the design decisions and
[AGENTS.md](AGENTS.md) for the contribution rules.
