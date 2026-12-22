<!--
@file        docs/GWQ.md
@description gwq installation, worktree configuration and shell integration.
@author      ca971
@license     MIT
@since       2026-12-22
@see         home/dot_config/gwq/config.toml, tools/gwq.zsh
-->

# gwq

[`gwq`](https://github.com/d-kuro/gwq) is a Git worktree manager with a
built-in fuzzy finder. Version 0.1.2 is installed by mise through the aqua
backend (`gwq = "aqua:d-kuro/gwq"`). It belongs to the `dev` feature, so the
`workstation` profile gets it. The repository-local `.mise.toml` also pins it
for the Bats/CI validation path.

The binary is locked for macOS/Linux x64 and arm64 in the global mise lock.
Update through the dotfiles/mise toolchain instead of `go install`.

## Configuration

The canonical config is
[`home/dot_config/gwq/config.toml`](../home/dot_config/gwq/config.toml),
deployed by chezmoi to `~/.config/gwq/config.toml`. `gwq config list` prints
the effective values.

- Worktrees live under `~/Projects/worktrees` and directories are created
  automatically.
- The naming template is
  `{{.Host}}/{{.Owner}}/{{.Repository}}={{.Branch}}`. The `=` keeps the source
  repository and each worktree as siblings in the same host/owner tree instead
  of nesting the worktree inside the source. Branch slashes and colons are
  sanitized to `-`.
- `finder.preview`, `ui.icons` and `ui.tilde_home` are enabled.
- `cd.launch_shell = false` enables the current-shell integration, and
  `cd.auto_cd_on_add = true` enters a newly created worktree automatically.
  Both rely on the Zsh completion wrapper below.

The global file is tracked by chezmoi. A per-repository `.gwq.toml` is local
project state and overrides the global file. It is untrusted by default;
gwq prompts before loading it because `setup_commands` run through `sh -c`.
Only accept a local config from a repository you trust.

An optional project example:

```toml
[[repository_settings]]
repository = "~/Projects/ai/my-project"
copy_files = [".env.example", "config/*.json"]
setup_commands = ["pnpm install"]
```

`copy_files` and `setup_commands` only affect new worktrees. `gwq` exposes the
template variables `Host`, `Owner`, `Repository`, `Branch`, `Hash` and `Path`
to setup commands.

## Shell integration

[`tools/gwq.zsh`](../tools/gwq.zsh) caches `gwq completion zsh`. The generated
script contains `__gwq_shim_cd` and a shell function that wraps `gwq cd` and
`gwq add`; `gwq cd` and `gwq add` then change the current shell instead of
spawning a nested shell. The cache is invalidated when the config file changes,
because the wrapper is only emitted when `launch_shell = false`.

## Daily workflow

```sh
gwq add -b feature/new-ui   # create and enter the new worktree
gwq add main                # existing branch
gwq cd                      # fuzzy pick a worktree
gwq list -g                 # all worktrees, across repositories
gwq status --watch          # live status dashboard
gwq exec feature/new-ui -- npm test
gwq remove -b feature/new-ui  # remove the worktree and its branch
```

The shell wrapper handles `gwq add` and `gwq cd`; the other commands use the
normal binary. `gwq tmux` is available for persistent long-running commands.

## Validation

The Bats deployment test checks the config values, the aqua/feature wiring and
that `gwq completion zsh` emits the shell integration. Run the normal suite with:

```sh
just check
gwq config list
```
