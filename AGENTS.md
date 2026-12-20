<!--
@file        AGENTS.md
@description Operating rules and contribution conventions for maintainers
              and agents working in this repository.
@author      ca971
@license     MIT
@since       2026-12-17
@see         README.md, docs/ARCHITECTURE.md
-->

# AGENTS.md

## Project

This repository is the v3 rebuild of my dotfiles. The archived v1 and v2 trees
live at `~/dotfiles-v1-archive` and `~/.dotfiles-v2-archive`; they must not be
modified.

## Start here

- Read `docs/AI-MEMORY.md` for the curated cross-AI handoff and `docs/CHEATSHEET.md`
  for the command reference.
- After a substantial change, update the snapshot/chronology in
  `docs/AI-MEMORY.md`; run `just backup-ai` before a handoff so the raw
  DeepSeek Harness session is included in the encrypted archive.

## Commands

```sh
just plan      # read-only diff from chezmoi
just apply     # apply managed files
just generate  # regenerate SSOT outputs
just check     # lint + tests
just doctor    # verify the managed state
just security  # secret scan
just startup   # startup budget
just install-nix # install Nix for the workstation profile
```

## Boundaries

- `home/` is the chezmoi source root. File names follow chezmoi conventions
  (`dot_` for a leading dot, `private_` for private files).
- Files that must be executable in the target use the `executable_` prefix;
  chezmoi does not infer the Unix execute bit from the source file mode.
- `home/dot_config/{git,tmux,tpm}/` hold public configuration; `home/private_dot_ssh/`
  holds SSH configuration and must stay private.
- Git hooks have one source in `home/dot_config/git/hooks/`, deployed to
  `~/.config/git/hooks/` and enabled globally through `core.hooksPath`. Do not
  copy hooks into `.git/hooks` or set `init.templateDir`; see
  `docs/GIT-HOOKS.md` and use `git hooks --check`.
- On macOS the launchd `com.openssh.ssh-agent` is the only SSH agent; do not
  reintroduce a shell-owned `ssh-agent -s` or the oh-my-zsh ssh-agent plugin.
  Load the signing key with `git signing-load` (TTL) and check with
  `git signing-doctor --agent`; see `docs/SSH-AGENT.md`.
- `home/dot_config/mise/` is the global workstation mise configuration.
  `.mise.toml` is only the repository/test toolchain.
- `definitions/` is the SSOT for aliases, environment, PATH candidates and
  profiles. `scripts/generate.py` writes the zsh fragments, the shared and
  generated PATH lists, the mise profile and the active manifests; those
  generated files are tracked and must not be hand-edited.
- `compat/` contains frozen v1 compatibility assets consumed by the secondary
  shells and the zsh theme. They are not produced by `scripts/generate.py`.
- Package ownership is documented in `docs/PACKAGE-OWNERSHIP.md`.
- `local/` is gitignored and may hold machine-local env overrides.
- `manifests/` contains profile-filtered package snapshots (Homebrew, Mac App Store,
  VS Code, Debian/Fedora/Arch and uv). Tests must not invoke real
  `brew`/`apt`/`dnf`/`pacman`/`uv` installs; use the fake-command test pattern
  or `DOTFILES_SKIP_PACKAGES=1`. Nix installation is profile-gated and can be
  skipped with `DOTFILES_SKIP_NIX=1`.
- `.mise.toml` owns the toolchain used by the repository.
- `justfile` is the only task interface. Do not add a Makefile or a second
  task runner.
- zsh is the primary interactive shell. Add other shells only when they are
  actually used and tested.

## Safety

- Never run `chezmoi apply` against the live `$HOME` while testing. Use a
  temporary `HOME` and XDG directories.
- Never modify the archived v1/v2 trees (`~/dotfiles-v1-archive`,
  `~/.dotfiles-v2-archive`), their Git history, or the live symlinks unless the
  user explicitly asks.
- Never put secrets, tokens, private keys, logs or shell history in the
  repository in plaintext. Only `encrypted_*.age` chezmoi sources may contain
  secrets; the age identity stays outside Git. See `docs/SECRETS.md`.
- Do not start, stop, or reload the live tmux server from tests.
- Do not commit, push, or rewrite history unless the user explicitly asks.
- The AI memory backup contains secrets; keep it encrypted and never commit it.

## Change protocol

1. Make a small, focused change.
2. Regenerate SSOT outputs when definitions change (`just generate`), then run
   `just check` and `just security`.
3. Report what changed and what was tested.
4. Leave the working tree reviewable; avoid `git add -A`. The SSOT outputs are
   intentionally tracked and must be committed with their definitions.
5. Update `docs/AI-MEMORY.md` when the architecture or project state changes.
