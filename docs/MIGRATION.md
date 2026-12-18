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
6. Remove or replace the old managed live symlinks; in particular:
   - `~/.zshenv`, `~/.gitconfig`, `~/.bash_profile`, `~/.bashrc`
   - `~/.config/fish`, `~/.config/nushell`
   - `~/.config/tmux`, `~/.config/mise`, `~/.config/tpm`
   - `~/.config/topgrade.toml`, `~/.config/colima`
   - the old `~/.config/nix/flake.nix` and `~/.config/nix/nix.conf` symlinks
     (keep the `~/.config/nix` directory itself)
   - `~/.config/atuin` (old symlink to the v1 `config/atuin` tree)
   - `~/.config/yt-dlp` (old symlink to the v1 `config/yt-dlp` tree)
   - `~/.hushlogin`, `~/.default-gems`, `~/.gemrc`, `~/.bundle`
   - other symlinks that point into the archived v1/v2 trees.
   Keep private SSH keys and other local data intact.
7. From the new `~/dotfiles`, run `sh bootstrap.sh` and then `just doctor`.
8. Verify the deployed targets and switch any remaining AI/tool symlinks.
9. Update README/AGENTS paths from `~/dotfiles-v3` to `~/dotfiles`.

## Safety

- Never replace `~/.ssh` wholesale; private keys and known_hosts must survive.
- Never replace `~/.gnupg` wholesale; only `gpg.conf` and `gpg-agent.conf`
  are managed, while keys and trust data must survive.
- The Colima `_lima` VM runtime is not versioned; the checked-in `ssh_config`
  contains generated v1 absolute paths and must be regenerated for the v3
  runtime.
- Keep the v1 archive repo (`dotfiles-v1-archive`) and remote intact.
- Keep the v2 archive available until the v3 environment has been validated.
