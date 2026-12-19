<!--
@file        docs/SSOT.md
@description Single-source-of-truth generation model for aliases,
              environment, plugins, profiles, and tools.
@author      ca971
@license     MIT
@since       2026-12-17
@see         README.md
-->

# Shell and profile SSOT

## Overview

Shell data and toolchain profiles are defined once in `definitions/` and
compiled by `scripts/generate.py`:

```text
definitions/aliases.toml  ─┐
definitions/env.toml      ─┼─> scripts/generate.py ─> home/dot_config/zsh/generated/*.zsh
definitions/init.toml     ─┤
definitions/plugins.toml  ─┤
definitions/profiles.toml ─┘                       ├─> home/dot_config/mise/conf.d/10-profile.toml
                                                   └─> manifests/uv-tools.active.txt
```

Generated files are tracked: the zsh fragments and mise profile are deployed
by chezmoi, while `manifests/uv-tools.active.txt` is consumed by the uv
installer. Do not edit them; edit the definitions and run `just generate`.
Frozen v1 compatibility snapshots under `compat/` are outside this generator;
see `compat/README.md`.

## Definitions

### Aliases

Aliases are grouped; a group can declare prerequisites and platform gates:

```toml
[aliases.eza]
meta = { requires = ["eza"], platforms = ["darwin", "linux"] }
ls = { command = "eza --icons --group-directories-first", description = "List files" }
```

- `meta.requires` is an OR-list: the group loads if any command exists.
- `meta.platforms` supports `darwin`, `linux` and `wsl` (`wsl` is treated as
  Linux at shell level).
- `meta.condition` is an optional shell condition.
- Alias entries support `command` and an optional `description`.

The current file is ported from the active v1 alias SSOT and extended with
Linux package-manager and systemd groups. Groups can be gated by platform and
tool availability, so one file serves macOS, Debian/Ubuntu, Fedora and Arch.

### Environment

```toml
[env.editor]
PAGER = { value = "${PAGER:-most}", description = "Default pager" }
```

Each entry supports `value`, `description`, `platforms`, `condition` and
`requires`. Values are shell expressions, so `${VAR:-default}` and command
substitutions are intentional. Default-style values preserve overrides from
the parent environment.

`local/local.env` (gitignored) is sourced after the generated environment and
therefore has the highest priority.

### Tool integrations

Interactive tool integrations are ported from v1 and live in `tools/`; helper
commands live in `functions/`. They are sourced in alphabetical order from
`.zshrc`. `definitions/init.toml` is intentionally empty and retained for
future guarded init entries.

The v1 startup hooks that symlinked or cloned configs under
`$DOTFILES_DIR/config` are disabled because v3 manages configs through
chezmoi. Helper commands that still target that legacy tree remain as ported
from v1 and may need adaptation when used.

The v1-compatible shell trees in `shells/` provide the shared POSIX
environment/PATH helpers and the Bash, Fish and Nushell configurations.
`generated/` contains the ported v1 aliases for those shells plus the zsh
color, icon and highlight data. `mise` remains shim-based rather than
activated.

### Zsh plugins

`definitions/plugins.toml` declares zinit-managed plugins with turbo load
strategies and ice modifiers.

```toml
[plugins.zsh-autosuggestions]
repo = "zsh-users/zsh-autosuggestions"
description = "Fish-like autosuggestions"
load = "turbo_0a"
[plugins.zsh-autosuggestions.ice]
lucid = true
atload = "_zsh_autosuggest_start"
```

The generated `plugins.zsh` bootstraps zinit under
`${XDG_DATA_HOME}/zinit` when missing, then loads the declared plugins.
Plugins are loaded after `compinit` and before the v1 tools/functions.
The first interactive shell fetches zinit and missing plugins, so network
access is required at that point.

### Profiles

`definitions/profiles.toml` ports the v2 toolchain profiles, with two v3
additions:

- `[meta] active = "full"` selects the profile used by `just generate`.
- `[meta] required_tools = ["uv"]` keeps tools needed by bootstrap and uv.

Profiles can `extends` another profile. The `full` profile sets `all = true`,
which means every tool currently declared by the global mise config.

The repository `.mise.toml` tools are always kept active. The generated
`10-profile.toml` narrows the **mise** toolchain through mise's `disable_tools`
setting. `manifests/uv-tools.active.txt` is generated from the same resolved
profile and filters uv tools by package name. Homebrew/system packages are
still governed by their full platform manifests.

Profile lists may only name tools provided by the global mise toolchain, the
repository `.mise.toml`, or the uv manifest. `scripts/generate.py` rejects an
unknown name instead of silently ignoring it.

The profile is selected by editing `[meta] active` and regenerating:

```sh
just generate
```

`DOTFILES_PROFILE=<name>` overrides the active profile for one generation.

## Generation and validation

```sh
just generate
just check        # includes `scripts/generate.py --check`
```

The generator validates TOML, unknown fields, variable/alias name collisions,
platform names and profile inheritance. It does not use network access or
third-party Python packages.
