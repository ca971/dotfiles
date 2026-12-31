<!--
@file        docs/WEZTERM-AUDIT.md
@description WezTerm configuration audit, scorecard and remediation record.
@author      ca971
@license     MIT
@since       2026-12-22
@see         home/dot_config/wezterm/, docs/TERMINALS.md, docs/GHOSTTY-AUDIT.md
-->

# WezTerm configuration audit

Audited on 2026-12-22 against the installed WezTerm build
**20261121-002403-ee6f3044** on macOS. Evidence came from
`wezterm --config-file wezterm.lua show-keys`, `wezterm ls-fonts --list-system`,
`wezterm ls-fonts --text`, a temporary Lua probe of the table returned by
`Core.build`, the upstream configuration reference and a comparison with the
just-audited Ghostty setup.

## Scorecard

This is a documented self-assessment, not an external certification.

| Area | Weight | Before | After | Reason |
| --- | ---: | ---: | ---: | --- |
| Correctness and validation | 18% | 7.5 | 9.8 | Native loading stays clean; dead fallback and unused internal setting removed. |
| Theme consistency | 14% | 6.0 | 9.9 | Local colour overrides now reach WezTerm; TokyoNight black matches Ghostty. |
| Typography and glyphs | 14% | 4.0 | 9.8 | Canonical family applies ExtraLight; Bold is genuinely bold. |
| Window and appearance | 12% | 6.5 | 9.6 | One opacity control instead of two multiplied layers; cursor aligned with Ghostty. |
| Keyboard and UX | 15% | 8.8 | 9.4 | Rich, documented bindings; theme cycle starts from the active palette. |
| Performance and memory | 10% | 7.5 | 9.0 | Cached detectors unchanged; scrollback raised to 100k lines. |
| Security and safety | 8% | 8.5 | 9.3 | Dangerous old-repository reinstall helper removed. |
| Maintainability and docs | 9% | 6.5 | 9.7 | Tracked-file notices corrected; 75 malformed LuaCATS module headers fixed. |
| **Weighted total** | **100%** | **6.9** | **9.6** | **Target met; remaining points are subjective visual/performance trade-offs.** |

## Critical findings fixed

1. **The font alias silently discarded the requested weight.** The config
   requested `weight = "ExtraLight"` for the alias `JetBrainsMono NFM`, but
   `wezterm ls-fonts` resolved the primary face as Regular. The same family
   name spelled canonically (`JetBrainsMono Nerd Font Mono`) does resolve
   ExtraLight (verified through CoreText). The local override now uses that
   canonical name.
2. **Bold text was not bold.** `bold_weight` was set to `ExtraLight`, the same
   as the regular weight. That overrode the font rule and removed all weight
   contrast from directory listings and bold text. `bold_weight` is now
   `Bold`; `ls-fonts` reports ExtraLight for Normal and Bold for
   `Intensity=Bold`.
3. **Local colour overrides were a no-op for the terminal palette.**
   `Colors.to_wezterm_scheme()` read `_active_palette` fields directly instead
   of the `Colors.ui`/`base`/`accent` getters. `local/colors.lua` could
   override status-bar colours but never the terminal scheme. The function now
   uses the getters for every scalar field. The active override is the
   intentional TokyoNight blue `#7aa2f7` instead of the debug magenta
   `#ff00ff`.
4. **TokyoNight black had drifted.** WezTerm's normal ANSI black was
   `#414868`, which is also bright black; upstream tokyonight.nvim and the
   generated Ghostty palette use `#15161e` for normal black. Fixed; the other
   15 ANSI entries already matched Ghostty exactly.
5. **Opacity was applied twice.** A `background` colour layer at 0.95 was
   combined with `window_background_opacity = 0.95` (≈ 0.9025 effective), and
   mixed the old and new background APIs that upstream explicitly advises not
   to mix. The redundant layer was removed; `window_background_opacity = 0.95`
   is now the sole transparency control (and the opacity toggle still works).
6. **A dead fallback and an unused setting remained.**
   `Noto Sans Mono` is not installed on this workstation and was dropped from
   the fallback list. The internal `bar.refresh_interval` setting was never
   read (the real control is `general.status_update_interval`) and was removed.
7. **Old shell helpers could overwrite the managed config.** `tools/wezterm.zsh`
   still contained the superseded `wezterm-enterprise` clone path. Running
   `wezterm-update` or `wezterm-reinstall` could replace the chezmoi-managed
   tree. Auto-clone/pull and destructive reinstall code were removed;
   `wezterm-info` now reports the tracked source and deployed paths, and
   `wezterm-update` points to `just apply`.
8. **Misleading ownership notices and annotations.** Files under
   `wezterm/local/` are now in the `local/wezterm/` SSOT (gitignored); only
   ignored. The false “gitignored” notices were corrected in `wezterm.lua`,
   the four local files and the cheat sheet. 75 malformed
   `--- @module "x""` headers were normalized.

## High-value additions

- **Scrollback:** 100,000 lines instead of the 10,000-line default, for
  agent/build logs. This is a deliberate memory trade-off.
- **Cursor parity with Ghostty:** `default_cursor_style = "SteadyBlock"`.
- **Predictable theme cycling:** `Leader+t` now starts from the currently
  active palette and advances to the next entry instead of jumping to an
  arbitrary index.
- **Clean local override contract:** colours, fonts, window opacity, padding,
  configuration size (150×40), scrollback and cursor are all expressed through
  the gitignored `~/dev/src/github.com/ca971/dotfiles/local/wezterm/` SSOT layer; credentials come from
  the `dot-secrets` session cache or `WEZTERM_*` environment variables.

## Follow-up: single-click focus on macOS

After reviewing the default macOS click-swallowing behaviour, this host opted
into **click-through**: `swallow_mouse_click_on_window_focus = false` in
`local/settings.lua`. WezTerm's macOS default remains `true` in the platform
override layer, so other hosts are unchanged. The first click on an inactive
WezTerm window now also reaches the pane; the trade-off is that the click that
raises the window can immediately act on terminal content. The pane-focus and
hover-focus settings were deliberately left alone.

## Verification performed

```sh
cd ~/dev/src/github.com/ca971/dotfiles/home/dot_config/wezterm
wezterm --config-file wezterm.lua show-keys >/dev/null  # exits 0, no warnings
wezterm ls-fonts --list-system | rg 'ExtraLight|weight="Bold"'
just terminal-check
just check
```

The built configuration was probed in a temporary wrapper: background
`#1a1b26`, foreground `#c0caf5`, split `#7aa2f7`, ANSI black `#15161e`,
`window_background_opacity = 0.95`, no `background` layer,
`window_padding = 20/20`, font size 14, 100,000 scrollback lines,
`SteadyBlock`, 46 custom keys and 14 top-level colour groups. `wezterm
show-keys` included both custom and default tables with no load errors.

The Bats guard asserts the font/bold fixes, colour override path, palette
colour, single opacity control, removed fallback, scrollback, cursor, owner
notices and the absence of the unsafe helper.

## Residual trade-offs

- `front_end = "WebGpu"`, `webgpu_power_preference = "HighPerformance"` and
  `max_fps = 120` are retained as the user's performance/smoothness choice;
  they can cost battery or GPU time compared with the defaults.
- The single opacity control remains the older `window_background_opacity`
  option because the existing toggle event depends on it. It is supported and
  works, and upstream's warning is about mixing it with a second `background`
  layer; that layer is gone. A future migration to the newer layering API
  would need the toggle rewritten at the same time.
- 100,000 scrollback lines and the GPU front end are deliberate resource
  choices. No real display/GPU benchmark was run.
- luacheck reports 0 errors and 64 warnings, mostly WezTerm callback arguments
  that the API requires; they were not suppressed globally.
- Visual taste and real-world GPU/display performance cannot be proven by a
  configuration test; the 9.6 score reflects the corrected correctness and
  maintainability issues.
