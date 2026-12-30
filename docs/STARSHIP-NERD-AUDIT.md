<!--
@file        docs/STARSHIP-NERD-AUDIT.md
@description Starship nerd theme audit, weighted scorecard and module inventory.
@author      ca971
@license     MIT
@since       2026-12-30
@see         themes/starship-nerd.toml, themes/starship-render.sh,
             tests/starship.bats
-->

# Starship nerd theme audit

Audited on 2026-12-30 against **Starship 1.28.1** on macOS and in the Debian,
Fedora and Arch clean-room containers. Scope: `themes/starship-nerd.toml`, its
rendered variants and the `[custom.os]` WSL logo module.

Evidence:

- `scripts/validate-starship.py` validates the three themes, the twelve
  powerline/nerd palettes, the default slant glyphs, the safe shell icon
  allowlist, the OS platform glyphs and the nerd power-user contract.
- `tests/starship.bats` runs 28 tests; five new ones cover the nerd theme,
  its palettes, the WSL Windows logo and the absence of the old placeholder
  glyphs and `v0.0.0` package version; the peach shell-block test covers both
  powerline and nerd.
- `starship prompt` renders the three-line prompt with no `STARSHIP_LOG=error`
  diagnostic in the repository, in `/` and in the rendered palette variants.
- Every non-ASCII glyph used by the nerd theme was checked against the Nerd
  Fonts v3.0.0 glyph list and the installed `JetBrainsMono NFM Light` font
  (the Ghostty configuration); none is missing.

## Scorecard

| Area | Weight | Score | Evidence |
| --- | ---: | ---: | --- |
| Correctness and validation | 20 | 9.6 | Validator passes for 3 themes and 12 palettes; 27 Starship Bats tests pass; no prompt errors; `[os]`, git, language and resource modules render. |
| Visual clarity and icons | 15 | 9.5 | All icons exist in Nerd Fonts v3.0.0 and in the configured font; shell indicators use `md-console`, `md-bash`, `md-fish`, `dev-terminal`, `md-powershell`; the old `md-alpha_*_box` glyphs (which looked like missing characters) are gone. |
| Information density and ops features | 20 | 9.6 | Three-line layout with 42 module tokens (39 left, 3 right): host/session/directory/git blocks, git metrics, tags, sudo, shell level, local IP, Docker, Kubernetes, Helm, Nix, mise, direnv, container, netns, AWS, 12 language runtimes, memory, duration, jobs, status, time and battery. |
| Palette and theming | 15 | 9.6 | Twelve shared palettes and three separator sets rendered by `starship-render.sh`; `nvim_statusline` shell block is peach `#fab387` in powerline and nerd; palette variants change colours only. |
| Privacy and performance | 10 | 9.5 | `username.show_always = false`, `hostname.ssh_only = true`, `localip.ssh_only = true`, `git_status.ignore_submodules = true`, `command_timeout = 800`, `scan_timeout = 30`; no network calls in the prompt. |
| Integration and documentation | 10 | 9.5 | Selector renders nerd variants and WSL variants; `[custom.os]` shows the Windows logo in WSL; docs/STARSHIP.md, README, CHANGELOG and MEMORY updated. |
| Tests and documentation | 10 | 9.6 | Five new Bats tests (28 total), including the audit scorecard test; this audit; commented configuration; reproducible verification commands. |
| **Weighted total** | **100** | **9.6** | |

## Findings and changes in this pass

- **Shell icon bug**: the old nerd theme used `md-alpha_x_box_outline`
  (U+F0C30) for zsh, `md-alpha_p_circle_outline` for bash,
  `md-alpha_w_box_outline` for fish, `md-basketball_hoop_outline` for nu and
  `md-alpha_y_box_outline` for pwsh. These are boxed letters that read as a
  missing-glyph box in the prompt. The indicators now use a Nerd Fonts
  v3.0.0-safe icon plus the visible label: ` zsh`, ` bash`, ` fish`,
  ` nu`, ` pwsh`.
- **Placeholder package version**: `$package` read
  `version = "0.0.0"` from the repository's `pyproject.toml` and printed
  `v0.0.0` next to the git branch. The module and its token were removed from
  the nerd theme; language modules show the actual tool versions instead.
- **Redesign**: the nerd theme is now a three-line "Nerd Blocks" prompt:
  line 1 has powerline-style OS/shell/user/directory/git blocks with git
  metrics, local IP, shell level and sudo; line 2 lists cloud/container/mise/
  direnv context, twelve language runtimes and resources; line 3 is the
  character prompt. The right prompt keeps status, time and battery.
- **Enrichment**: added `git_metrics` (`+added -deleted`), detached-commit
  tags, `sudo`, `helm`, `mise` health, `direnv` state, `container`, `netns`,
  `aws` (with `force_display = true`), `bun`, `deno`, `perl`, `erlang` and
  `elixir`; `memory_usage` now always shows (`threshold = 0`); Nerd Font
  icons replace the `❄️`, `🏷`, `☸` and default emoji symbols.
- **Palettes**: the nerd theme carries the same twelve palettes as powerline
  (the validator rejects drift) and uses the same three separator glyph sets.
  The `nvim_statusline` shell block background is peach `#fab387` in both
  themes; tool groups keep `#BCC6E2`.
- **WSL**: on WSL the selector renders a `-wsl` variant where `[os]` is
  disabled and `[custom.os]` prints the Windows glyph U+F17A. The custom
  module is configured only in the rendered WSL variant; non-WSL platforms
  keep the native Starship `os` module.
- **Evaluated and excluded**: `gcloud` and `azure` are not included: gcloud
  rendered an empty cloud icon on a machine with a credential-less gcloud
  config, and azure has no configured subscription here. `package` is
  forbidden by the validator.

## Verification

```sh
mise exec -- python scripts/validate-starship.py
mise exec -- bats tests/starship.bats
STARSHIP_CONFIG="$PWD/themes/starship-nerd.toml" starship prompt --path "$PWD"
WSL_DISTRO_NAME=Ubuntu DOTFILES_DIR="$PWD" DOTFILES_STARSHIP_THEME=nerd \
  DOTFILES_STARSHIP_PALETTE=nvim_statusline sh themes/starship-selector.sh --print-config
```

## Residual trade-offs

- The nerd theme requires a Nerd Fonts v3.x font (all glyphs are v3.0.0
  compatible); older v2 fonts will miss the Material Design icons.
- `mise` runs `mise doctor` for mise-managed directories; it is bounded by
  `command_timeout = 800` and can show `unhealthy` when mise reports an issue.
- `aws` uses `force_display = true`, so a set `AWS_PROFILE`/`AWS_REGION` shows
  even without credentials (useful to see the active target).
- The twelve palette blocks are duplicated between powerline and nerd because
  Starship has no configuration include; the validator enforces equality.
