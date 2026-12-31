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
definitions/path.toml     ─┤
definitions/plugins.toml  ─┤
definitions/profiles.toml ─┤                       ├─> home/dot_config/mise/conf.d/10-profile.toml
definitions/terminal-fonts.toml ─> scripts/generate.py ─> home/dot_config/ghostty/conf.d/10-font.conf
                                                      └─> home/dot_config/wezterm/core/font_spec.lua
                                                   ├─> home/dot_config/nvim/lua/generated/host_profile.lua
                                                   ├─> shells/shared/{env.generated,path-candidates}.sh
                                                   ├─> shells/bash/generated/aliases.bash
                                                   ├─> shells/fish/generated/{env,aliases,path-candidates}.fish
                                                   ├─> home/dot_config/nushell/generated/{env,aliases,path-candidates}.nu
                                                   ├─> home/dot_config/powershell/generated/{env,path-candidates}.ps1
                                                   ├─> home/dot_local/share/powershell/Modules/DotfilesAliases/DotfilesAliases.{psm1,psd1}
                                                   ├─> manifests/uv-tools.active.txt
                                                   ├─> manifests/{Brewfile,Brewfile.mas,Brewfile.vscode}
                                                   ├─> manifests/{debian,fedora,arch}-packages.txt
                                                   └─> manifests/flatpak-apps.active.txt
```

Generated files are tracked: the zsh fragments, mise profile, Neovim host
profile and the shared terminal font configs (Ghostty `10-font.conf` and WezTerm
`core/font_spec.lua`) are deployed by chezmoi, while the active uv and
host-package manifests are consumed by their installers. Do not edit them;
edit the definitions or the tagged manifest sources and run `just generate`.

Machine-local overrides are outside this generator and outside Git: they live
only in `~/dev/src/github.com/ca971/dotfiles/local/` (shell hooks, `ghostty/99-local.conf`,
`wezterm/*.lua`). See [LOCAL-OVERRIDES.md](LOCAL-OVERRIDES.md).
Frozen v1 theme snapshots under `compat/` are outside this generator; see
`compat/README.md`. Shell alias snapshots were retired in Lot 2 and are now
generated from `definitions/aliases.toml`.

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
- Alias entries support `command`, an optional `description`, and the same
  `platforms`/`requires`/`condition` gates as groups.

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
therefore has the highest priority for every shell. The zsh, Bash-compatible,
Fish and Nushell outputs are generated from the same definitions. Fish and
Nushell read native files; only the arbitrary POSIX `local.env` still passes
through Bash, and only its exported names are imported. Avoid hand-maintaining
a second variable list.

The portable Bash and Fish alias files are generated from
`definitions/aliases.toml` with a conservative filter (275 aliases without
shell expansion or operators), preserving tool and platform conditions. The
complex aliases remain zsh-only. The detailed contract lives in
[SHELLS.md](SHELLS.md).

### PATH

`definitions/path.toml` is the ordered candidate list. The generator emits a
shared zsh/Bash array, a Fish list and a Nushell function from the same order.
Every shell filters missing/relative/empty entries and duplicates; the zsh
cleaner also removes world-writable entries when running as root. Rebuilds run
for interactive shells and for non-interactive login shells. `pathshow` is the
single user-facing audit command.

### Tool integrations

Interactive tool integrations live in `tools/`; helper commands live in
`functions/`. `.zshrc` loads `lazy-tools.zsh` first; tools registered there are
loaded on demand, while active terminal integrations stay eager.
`definitions/init.toml` is intentionally empty and retained for future guarded
init entries.

The v1 `$DOTFILES_DIR/config` paths in helpers have been migrated to the v3
`home/dot_config` source or the deployed XDG paths. Startup hooks that
symlinked or cloned configs are disabled because v3 manages configs through
chezmoi.

The `shells/` tree provides the generated environment/PATH/alias fragments and
the Bash and Fish configurations; Nushell is configured directly from
`home/dot_config/nushell/`; PowerShell uses
`home/dot_config/powershell/` and the generated `DotfilesAliases` module under
`home/dot_local/share/powershell/Modules/`. The support contract is
[SHELLS.md](SHELLS.md). Fish, Nushell and PowerShell consume native generated
environments and no longer source the Bash environment at startup; only the
`local.env` compatibility fallback calls Bash, and only for its exported
names. `mise` remains shim-based rather than activated.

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
access is required at that point. Both ordinary plugin refs and snippet URLs
must carry complete 40-character commit IDs. A few conditional plugins remain
in `plugins-extra.zsh`, likewise pinned with `ver"..."` or explicit commit URLs.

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

The active profile is also written to
`home/dot_config/nvim/lua/generated/host_profile.lua`, which selects the
matching Neovim host profile in `lua/users/<profile>/`. See
[NVIM.md](NVIM.md) for the editor defaults and validation. The generator rejects
dotfiles profiles without a matching Neovim host profile.

`[meta] active = "workstation"` selects the profile used by `just generate`.
Per host, `definitions/hosts.toml` maps the short hostname to a profile
(`[hosts]` → `"my-macbook" = "workstation"`); `scripts/generate.py` looks it up
when `DOTFILES_PROFILE` is unset. Precedence: `--profile` → `DOTFILES_PROFILE`
→ `hosts.toml` → `[meta] active`. `DOTFILES_HOSTNAME` overrides the hostname
lookup (tests). 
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
Feature overrides affect toolchain outputs and the generated Neovim capability
gates; host-package manifests stay with the host profile.

Runtime installers read the generated profile snapshot
(`# Active profile:` / `# Active features:` in `10-profile.toml`), not
`definitions/profiles.toml`, through `scripts/profile-helper.sh`. For a
transient override, pass the same variables when running `just check`.

Nix installation and Nix trust setup are gated to the `workstation` host.
Hermes Agent installation is gated by the `ai` feature. pCloud Desktop is a
workstation-only host exception and is installed only on macOS.

## Generation and validation

```sh
just generate
just check        # includes `scripts/generate.py --check`
```

The generator validates TOML, unknown top-level sections and fields,
variable/alias name collisions, platform names, feature references, complete
mise/uv feature coverage, full 40-hex commit pins for plugins/snippets and
duplicate uv-tool entries. It does not use network access or third-party Python
packages.
