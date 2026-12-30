-- ═══════════════════════════════════════════════════════════════════════════
-- @file        home/dot_config/wezterm/core/font_spec.lua
-- @description Shared terminal font specification — generated from
--              definitions/terminal-fonts.toml by scripts/generate.py.
-- @author      ca971
-- @license     MIT
-- @since       2026-12-30
-- @see         definitions/terminal-fonts.toml, core/fonts.lua
-- ═══════════════════════════════════════════════════════════════════════════

return {
  family = "JetBrainsMono Nerd Font Mono",
  fallbacks = { "CaskaydiaCove Nerd Font", "Iosevka Nerd Font" },
  size = 14.0,
  features = { "calt=1", "liga=1" },
  weights = {
    extralight = { weight = "ExtraLight", italic = false },
    extralight_italic = { weight = "ExtraLight", italic = true },
    light = { weight = "Light", italic = false },
    light_italic = { weight = "Light", italic = true },
    regular = { weight = "Regular", italic = false },
    bold = { weight = "Bold", italic = false },
    italic = { weight = "Regular", italic = true },
    bold_italic = { weight = "Bold", italic = true },
  },
}
