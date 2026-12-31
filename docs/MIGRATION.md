<!--
@file        docs/MIGRATION.md
@description Historical migration procedure and safety rules for the
              v1/v2-to-v3 cutover.
@author      ca971
@license     MIT
@since       2026-12-17
@see         README.md
-->

# Migration to `~/dotfiles`

> **Historical note (2026-12-31):** this page records the v1/v2 → v3 cutover
> at `~/dotfiles`. The active v3 checkout now lives at
> `~/dev/src/github.com/ca971/dotfiles`; see
> [DEV-ENVIRONMENT.md](DEV-ENVIRONMENT.md). Paths below are historical.

The v3 repository is active at `~/dotfiles`. This document records the
one-time cutover procedure; the `~/dotfiles-v3` paths below are historical.
The v1 and v2 trees are archived at `~/dotfiles-v1-archive` and
`~/.dotfiles-v2-archive`.

## Why a directory swap is not enough

The old `~/dotfiles` (v1) and `~/.dotfiles` (v2) use symlinks into their
internal layouts. The v3 repository uses chezmoi: source files live under
`home/`, and targets are applied into `$HOME`.

Replacing `~/dotfiles` with the v3 checkout while the old symlinks still
exist would leave links pointing at paths that no longer exist in the new
layout. The live links must therefore be removed or replaced as part of the
cutover, not merely retargeted to a new directory name.

## Cutover checklist

1. Finish and validate the v3 profiles and tests.
2. Confirm the backup of the dirty v1 and v2 working trees is current.
3. Preserve machine-local files before archiving v1:
   ```sh
   mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/git"
   [ -f ~/dotfiles/local/gitconfig.local ] && cp -n ~/dotfiles/local/gitconfig.local \
     "${XDG_CONFIG_HOME:-$HOME/.config}/git/local.gitconfig"
   [ -f ~/dotfiles/local/gitconfig.work ] && cp -n ~/dotfiles/local/gitconfig.work \
     "${XDG_CONFIG_HOME:-$HOME/.config}/git/work.gitconfig"
   mkdir -p ~/dotfiles-v3/local
   [ -f ~/dotfiles/local/local.env ] && cp -n ~/dotfiles/local/local.env \
     ~/dotfiles-v3/local/local.env
   [ -f ~/dotfiles/local/local.zsh ] && cp -n ~/dotfiles/local/local.zsh \
     ~/dotfiles-v3/local/local.zsh
   [ -f ~/dotfiles/local/secrets.zsh ] && cp -n ~/dotfiles/local/secrets.zsh \
     ~/dotfiles-v3/local/secrets.zsh
   mkdir -p ~/.ssh/local.d
   cp -n ~/dotfiles/local/ssh_config_*.conf ~/.ssh/local.d/ 2>/dev/null || true
   ```
4. Archive the old directories, for example:
   - `~/dotfiles` -> `~/dotfiles-v1-archive`
   - `~/.dotfiles` -> `~/dotfiles-v2-archive`
5. Move `~/dotfiles-v3` to `~/dotfiles`.
6. Remove old managed symlinks with the controlled helper. From the moved v3
   checkout:
   ```sh
   ./scripts/cutover-symlink-cleanup.sh           # dry run
   ./scripts/cutover-symlink-cleanup.sh --apply   # requires v3 at ~/dotfiles
   ```
   It only unlinks known entries whose target is inside `~/dotfiles`,
   `~/.dotfiles` or `~/dotfiles-v3`; it never removes directories, GPG keys,
   SSH keys, or non-symlink files. It covers the old shell/config links,
   Git home links, GPG config links, and SSH `config.d` links.

   Manually review the exceptions:
   - `~/.zprofile` is a regular file in v1; save its Hermes PATH lines before
     v3 replaces it.
   - Copy local SSH fragments to `~/.ssh/local.d/` before removing the old
     `~/.ssh/config.d` symlinks (the v3 SSH config includes both trees).
   - Keep `~/.local/share/gnupg` (active v1 GPG home and keys) and leave the
     separate `~/.gnupg` directory untouched during the initial cutover. v3
     manages the configs under `~/.local/share/gnupg`. On 2026-12-20 the two
     homes were consolidated: the legacy public keys were imported, its home
     was archived and `~/.gnupg` became a symlink to the XDG home. See
     [GPG.md](GPG.md).
   - AI tool directories such as `~/.codex` and `~/.hermes` are real
     directories and must be reviewed separately. Links that target
     `~/.dotfiles/...` must be retargeted to `~/.dotfiles-v2-archive/...` if
     the AI configuration is not imported into v3. The current migration
     intentionally leaves these links on the v2 archive because the files
     include personal memory and generated skills.
7. From the new `~/dotfiles`, run `sh bootstrap.sh` and then `just doctor`.
8. Verify the deployed targets and switch any remaining AI/tool symlinks.
   Shells started before the cutover can inherit the old
   `ZDOTDIR=~/dotfiles/shells/zsh`; the v3 checkout keeps
   `shells/zsh/.zshenv` as a bridge so those sessions load
   `~/.config/zsh`.
9. Update README/AGENTS paths from `~/dotfiles-v3` to `~/dotfiles`.

## Safety

- Never replace `~/.ssh` wholesale; private keys and known_hosts must survive.
- Never replace `~/.local/share/gnupg` wholesale; `gpg.conf`,
  `gpg-agent.conf` and `dirmngr.conf` are managed, while keys and trust data
  must survive. Keep `~/.gnupg` pointing at that home.
- The Colima `_lima` VM runtime is not versioned. Its `ssh_config` is generated
  by Colima at start time and is intentionally not managed; `colima.yaml` is
  managed, and Colima may reformat it.
- Keep the v1 archive repo (`dotfiles-v1-archive`) and remote intact.
- Keep the v2 archive available until the v3 environment has been validated.
