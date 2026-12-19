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

Shell data, machine profiles and toolchain features are defined once in
`definitions/` and compiled by `scripts/generate.py`:

```text
definitions/aliases.toml  ─┐
definitions/env.toml      ─┼─> scripts/generate.py ─> home/dot_config/zsh/generated/*.zsh
definitions/init.toml     ─┤
definitions/plugins.toml  ─┤
definitions/profiles.toml ─┘                       ├─> home/dot_config/mise/conf.d/10-profile.toml
                                                   ├─> manifests/uv-tools.active.txt
                                                   ├─> manifests/{Brewfile,Brewfile.mas,Brewfile.vscode}
                                                   ├─> manifests/{debian,fedora,arch}-packages.txt
                                                   └─> manifests/flatpak-apps.active.txt
```

Generated files are tracked: the zsh fragments and mise profile are deployed
by chezmoi, while the active uv and host-package manifests are consumed by
their installers. Do not edit them; edit the definitions or the tagged
manifest sources and run `just generate`.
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

### Machine profiles and toolchain features

`definitions/profiles.toml` defines three **host profiles**: `minimal`,
`server` and `workstation`. A host profile selects both:

- the system package/cask and Flatpak application views, through
  `# @profiles:` tags in `manifests/sources/`;
- a set of additive **toolchain features** from `[features.*]`.

The feature sets are `core`, `dev`, `devops`, `data`, `ai`, `diagnostics`
and `personal`. Profiles do not have `extends`, `all` or `tools` fields any
more; they only list features. `workstation` explicitly selects every feature
and therefore covers the full mise and uv toolchain. `minimal` selects only
`core`; `server` selects `core` and `diagnostics`.

`[meta] active = "workstation"` selects the profile used by `just generate`.
`[meta] required_tools = ["uv", "perl"]` and the repository `.mise.toml`
tools are always kept active. The generated `10-profile.toml` narrows the mise
toolchain through `disable_tools`; `manifests/uv-tools.active.txt` is filtered
by the same selected features. `manifests/Brewfile`, `Brewfile.mas`,
`Brewfile.vscode` and the three Linux package lists are filtered by the host
profile and consumed by `scripts/install-system-packages.sh`.
`manifests/flatpak-apps.active.txt` is generated from
`manifests/sources/flatpak-apps.txt` and consumed by
`scripts/install-flatpak-apps.sh` on Linux; only `workstation` selects entries.

Feature tool lists may only name tools provided by the global mise toolchain,
the repository `.mise.toml`, or the uv manifest. The generator rejects unknown
names, duplicate entries, unknown features and any mise/uv tool that is not
assigned to at least one feature.

The profile is selected by editing `[meta] active` and regenerating:

```sh
just generate
DOTFILES_PROFILE=server just generate
DOTFILES_PROFILE=minimal DOTFILES_FEATURES="dev ai" just generate
```

`DOTFILES_PROFILE=<name>` overrides the host profile for one generation.
`DOTFILES_FEATURES` (or `--features`) **adds** comma/space-separated toolchain
features for that generation; it does not replace the profile's features.
`python3 scripts/generate.py --print-features` prints the effective list.
Feature overrides affect toolchain outputs only; host-package manifests stay
with the host profile.

Nix installation and Nix trust setup are gated to the `workstation` host.
Hermes Agent installation is gated by the `ai` feature. pCloud Desktop is a
workstation-only host exception and is installed only on macOS.

## Generation and validation

```sh
just generate
just check        # includes `scripts/generate.py --check`
```

The generator validates TOML, unknown fields, variable/alias name collisions,
platform names, feature references and complete mise/uv feature coverage. It
does not use network access or third-party Python packages.
