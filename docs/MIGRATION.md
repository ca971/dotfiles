# Migration to `~/dotfiles`

The v3 repository is currently developed at `~/dotfiles-v3`.
The final destination is `~/dotfiles`.

The cutover is deliberately deferred until the implementation is complete.
Do not rename or swap the old trees yet.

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
3. Archive the old directories, for example:
   - `~/dotfiles` -> `~/dotfiles-v1-archive`
   - `~/.dotfiles` -> `~/dotfiles-v2-archive`
4. Move `~/dotfiles-v3` to `~/dotfiles`.
5. Remove or replace the old managed live symlinks; in particular:
   - `~/.zshenv`, `~/.gitconfig`
   - `~/.config/tmux`, `~/.config/mise`, `~/.config/tpm`
   - `~/.config/yt-dlp` (old symlink to the v1 `config/yt-dlp` tree)
   - other symlinks that point into the archived v1/v2 trees.
   Keep private SSH keys and other local data intact.
6. From the new `~/dotfiles`, run `sh bootstrap.sh` and then `just doctor`.
7. Verify the deployed targets and switch any remaining AI/tool symlinks.
8. Update README/AGENTS paths from `~/dotfiles-v3` to `~/dotfiles`.

## Safety

- Never replace `~/.ssh` wholesale; private keys and known_hosts must survive.
- Keep the v1 archive repo (`dotfiles-v1-archive`) and remote intact.
- Keep the v2 archive available until the v3 environment has been validated.
