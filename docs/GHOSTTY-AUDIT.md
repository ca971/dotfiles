<!--
@file        docs/GHOSTTY-AUDIT.md
@description Ghostty 1.4 configuration audit, scorecard and remediation record.
@author      ca971
@license     MIT
@since       2026-12-22
@see         home/dot_config/ghostty/, docs/TERMINALS.md
-->

# Ghostty configuration audit

Audited on 2026-12-22 against **Ghostty 1.4.0 (stable)** on macOS, using
`ghostty +validate-config`, `ghostty +show-config --default --docs`,
`ghostty +explain-config`, `ghostty +list-fonts`, the 1.4.0 release notes and
comparison with popular public Ghostty configurations.

## Scorecard

This is a documented self-assessment, not an external certification.

| Area | Weight | Before | After | Reason |
| --- | ---: | ---: | ---: | --- |
| Correctness and validation | 20% | 6.0 | 9.8 | Removed three unknown/deprecated keys; native validator is clean. |
| Theme consistency | 15% | 4.0 | 10.0 | One palette pipeline; effective background/foreground are Tokyo Night. |
| Typography and glyphs | 15% | 5.0 | 9.8 | JetBrainsMono Nerd Font Mono primary with CaskaydiaCove/Iosevka fallbacks, generated from definitions/terminal-fonts.toml; every Starship nerd glyph is covered. |
| Keyboard and UX | 15% | 8.0 | 9.5 | Command palette, quick-terminal tuning, command notifications, SSH features, preserve-zoom. |
| Appearance and layout | 10% | 7.0 | 9.4 | Balanced/extended padding, matched WezTerm spacing and translucency, resize overlay placement. |
| Performance and memory | 10% | 8.0 | 9.0 | 1.4 byte-based compressed scrollback; no risky vsync override. |
| Security and privacy | 8% | 9.0 | 9.3 | Clipboard permissions stay conservative; broken options and misleading security notes removed. |
| Maintainability and docs | 7% | 7.0 | 8.8 | Tests, corrected defaults, no placeholders or dead font maps. |
| **Weighted total** | **100%** | **6.5** | **9.5** | **Target met; the remaining gap is subjective visual taste and hardware-specific benchmarking.** |

## Critical findings fixed

1. **Two conflicting themes were active.** `theme/active.lua` selected
   `tokyonight-night`, but `conf.d/20-colors.conf` still contained a
   Catppuccin Mocha palette and `99-local.conf` also set
   `theme = TokyoNight Night`. Ghostty explicitly says that explicit
   `palette`/`background`/`foreground` values override the theme, so the
   effective colors were Catppuccin, not Tokyo Night. The palette was
   regenerated with `nvim -l scripts/sync-theme.lua` and the `theme` override
   was removed. The theme pipeline is now single-source:
   `theme/active.lua` → `scripts/sync-theme.lua` → `conf.d/20-colors.conf`.
   The effective background/foreground are `#1a1b26` / `#c0caf5`.
2. **Invalid font names.** The config requested `JetBrains Mono`,
   `JetBrains Mono Bold`, `JetBrains Mono Italic` and
   `JetBrains Mono Bold Italic`, none of which exist on this workstation.
   The working font was hidden in a second, machine-local `font-family`
   line. The four styles now come from `conf.d/10-font.conf`, generated from
   `definitions/terminal-fonts.toml`: JetBrainsMono Nerd Font Mono primary
   (Nerd Fonts v3.5.1, cask `font-jetbrains-mono-nerd-font`) with CaskaydiaCove
   and Iosevka Nerd Font fallbacks, matching WezTerm. Machine-local overrides
   live only in `local/ghostty/99-local.conf`; the tracked duplicate is gone.
3. **Dead icon mapping.** Ten `font-codepoint-map` entries targeted
   `Symbols Nerd Font Mono`, which is not installed. The selected
   `JetBrainsMono Nerd Font Mono` already contains its Nerd Font glyphs, so
   the dead mappings were removed.
4. **Deprecated or unknown options in a 1.4 config.**
   - `scrollback-limit` → `scrollback-limit-bytes` (1.4 rename, with the
     comment corrected from “100000 lines” to a 100 MB byte limit).
   - `background-blur-radius` → `background-blur`.
   - `bold-is-bright` does not exist in Ghostty; the block was removed.
5. **Stale documentation and ownership text.** Removed placeholder author/
   repository metadata, the false “99-local is gitignored/created by
   install.sh” claims and several inaccurate `@default` values. `99-local.conf`
   is tracked and now intentionally empty by default.

## High-value additions

- **Window polish matching WezTerm:** 20 pt balanced padding with
  `window-padding-color = extend`, 150×40 grid, 0.95 opacity with blur 10,
  bottom-right resize overlay, zoom preserved while navigating splits.
- **Quick terminal:** explicit top placement, 40 % height, current mouse
  screen, autohide and a 0.12 s animation. The existing global
  `Ctrl+\`` binding opens it.
- **Useful notifications:** command-finished notifications for unfocused
  windows after 10 seconds (`no-bell,notify`); clipboard-copy toasts are
  suppressed while config-reload notifications remain.
- **Stronger shell integration:** added the default `path` feature plus
  `ssh-env` and `ssh-terminfo`; sudo integration remains enabled.
- **Keyboard completeness:** `Ctrl+Shift+P` opens the command palette and
  `Ctrl+Shift+A` selects all, alongside the existing split/tab/search set.
- **Default clarifications:** macOS `window-vsync = true` is explicit and
  documented (disabling it is intentionally avoided); mouse/cursor/auto-update
  defaults in comments now match 1.4.

## Verification

```sh
cd ~/dev/src/github.com/ca971/dotfiles/home/dot_config/ghostty
ghostty +validate-config --config-file=config       # exits 0
ghostty +show-config --changes-only | less           # inspect effective values
just terminal-check                                   # native + Bats guards
mise exec -- bats tests/configs.bats --filter 'Ghostty 1.4 audit'
```

The Bats guard asserts the single palette source, the installed font faces,
the absence of the three obsolete option names and the new UX settings.

## Residual trade-offs

- The 100 MB scrollback cap is a deliberate convenience/memory trade-off;
  Ghostty 1.4 scrollback compression is enabled. Lower the byte limit for many
  simultaneous surfaces.
- `copy-on-select = clipboard` remains explicit: mouse selection writes to the
  system clipboard and clipboard reads still prompt (`clipboard-read = ask`).
- Translucency/blur (0.95 / 10) mirrors the active WezTerm appearance. macOS
  native fullscreen ignores opacity by design.
- No custom GPU shader or background image is enabled, avoiding continuous
  render cost and visual noise.
- Visual taste and real GPU/display benchmarking cannot be proven by a config
  test; the 9.5 total leaves room for personal preference without open defects.
