# Package manifests

These files reproduce the current workstation's package state.

- `Brewfile` — Homebrew taps, formulae and casks. Direct entries only;
  Homebrew resolves transitive dependencies.
- `Brewfile.mas` — Mac App Store apps. Requires `mas` and an Apple ID
  signed into the App Store.
- `Brewfile.vscode` — VS Code extensions. Requires the `code` CLI.
- `uv-tools.txt` — uv tools pinned to exact versions. Each line is passed
  as arguments to `uv tool install --force`.

`bootstrap.sh` installs these after applying the dotfiles, unless
`DOTFILES_SKIP_PACKAGES=1` is set.

## Regenerating

```sh
brew bundle dump --file=/tmp/Brewfile --force
# Split ^(tap|brew|cask) into Brewfile, ^mas into Brewfile.mas,
# and ^vscode into Brewfile.vscode.
uv tool list --show-version-specifiers --show-extras --show-with --show-python
```

`comfy` was added explicitly: Comfy Desktop is installed but Homebrew no
longer reports it as an installed cask, so `brew bundle dump` omits it.
The old `comfyui` and `cursor` cask aliases are not kept in the manifest;
their canonical casks are `comfy` and `grok-build-app`.
