<!--
@file        docs/NANO-AUDIT.md
@description GNU nano 9.4 configuration audit, scorecard and syntax inventory.
@author      ca971
@license     MIT
@since       2026-12-30
@see         home/dot_config/nano/nanorc.tmpl, tests/nano.bats
-->

# nano configuration audit

Audited on 2026-12-30 against **GNU nano 9.4** (Homebrew formula `nano`) on
macOS. Note: `/usr/bin/nano` on macOS is UW Pico 5.09, not GNU nano, so the
Homebrew formula is installed and listed in the workstation Brewfile.

Evidence:

- the managed config (rendered from `home/dot_config/nano/nanorc.tmpl` into
  `~/.config/nano/nanorc`) loads with no "Mistakes" banner in a pty on TOML
  and justfile samples; 44 syntax files are included from
  `/opt/homebrew/share/nano/*.nanorc` (macOS) or `/usr/share/nano/*.nanorc`
  (Linux);
- `nano --version` reports GNU nano 9.4; the custom TOML and justfile syntaxes
  cover the two common formats nano 9.4 does not ship;
- `tests/nano.bats` passes.

## Scorecard

| Area | Weight | Score | Evidence |
| --- | ---: | ---: | --- |
| Correctness and validation | 20 | 9.6 | No "Mistakes" in a pty on TOML and justfile samples; 44 system syntaxes plus 2 custom syntaxes; Bats test validates the rendered config. |
| Theme and consistency | 15 | 9.5 | Catppuccin Mocha UI colours (title mauve, status mint, prompt sky, error rosy, numbers yellow, minibar mauve) using nano named colours and 3-digit hex, matching bat/btop/Starship. |
| Editing UX | 20 | 9.5 | autoindent, afterends, linenumbers, mouse, softwrap, atblanks, tabsize 2 + tabstospaces, smarthome, wordbounds, zap, trimblanks, colonparsing, multibuffer, quickblank, jumpyscrolling, historylog, positionlog, constantshow, indicator, minibar, stateflags, guidestripe 100. |
| Syntax coverage | 15 | 9.5 | 44 bundled syntaxes included per OS plus custom TOML and justfile highlighting. |
| Integration | 10 | 9.5 | chezmoi template selects the include directory per OS; `nano` added to the workstation Brewfile; documented. |
| Tests and documentation | 20 | 9.5 | `tests/nano.bats`, this audit, commented config. |
| **Weighted total** | **100** | **9.5** | |

## Verification

```sh
mise exec -- bats tests/nano.bats
/opt/homebrew/bin/nano --version
nano ~/.config/nano/nanorc
```

## Findings and changes in this pass

- Added GNU nano 9.4 (Homebrew) to the workstation manifest and the managed
  configuration `home/dot_config/nano/nanorc.tmpl` (rendered per OS by
  chezmoi).
- Catppuccin Mocha UI palette via nano named colours / 3-digit hex, all
  bundled syntax files included for the host OS, custom TOML and justfile
  syntaxes, and the full power-user option set above.
- Nano rejects 6-digit hex colours, the `bright*` prefix and invalid glob
  regexes (`*.toml`, `*.just`) as "Mistakes"; the config uses the supported
  forms (`mauve`, `mint`, `sky`, `rosy`, `#111`, `\.toml$`).

## Residual trade-offs

- The include path is OS-specific (template), so a host without nano's syntax
  directory would show a mistake; nano is installed through Homebrew on macOS
  and skipped elsewhere by the test when GNU nano is absent.
- `/usr/bin/nano` on macOS is Pico and does not read this config; invoke the
  Homebrew binary (`nano` on PATH) or add `/opt/homebrew/bin` first.
