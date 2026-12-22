--- @module "local.colors"
--- @description Local color overrides.
--- This tracked file holds non-secret local color overrides.
--- Only local/secrets.lua is gitignored.
--- Uses dot-notation paths matching the structure in core/colors.lua.
--- Only uncomment and modify the colors you want to override.
--- All other colors are inherited from the active theme.
---
--- Format: All colors use hex notation "#RRGGBB".
---
--- @author Local Configuration
--- @see core/colors.lua for the complete palette structure

return {

  ---------------------------------------------------------------------------
  -- BASE SURFACE COLORS
  -- Background and text surface colors (dark to light).
  ---------------------------------------------------------------------------

  -- ["base.crust"]     = "#11111b",   -- Darkest background (behind everything)
  -- ["base.mantle"]    = "#181825",   -- Slightly lighter than crust
  -- ["base.base"]      = "#1e1e2e",   -- Main terminal background
  -- ["base.surface0"]  = "#313244",   -- Elevated surface (panels, popups)
  -- ["base.surface1"]  = "#45475a",   -- Higher elevation surface
  -- ["base.surface2"]  = "#585b70",   -- Highest elevation surface
  -- ["base.overlay0"]  = "#6c7086",   -- Overlay backgrounds
  -- ["base.overlay1"]  = "#7f849c",   -- Higher overlay
  -- ["base.overlay2"]  = "#9399b2",   -- Highest overlay
  -- ["base.subtext0"]  = "#a6adc8",   -- Dimmed text
  -- ["base.subtext1"]  = "#bac2de",   -- Slightly dimmed text
  -- ["base.text"]      = "#cdd6f4",   -- Primary text color

  ---------------------------------------------------------------------------
  -- ACCENT COLORS
  -- Vibrant colors for highlighting, indicators, and emphasis.
  ---------------------------------------------------------------------------

  -- ["accent.rosewater"] = "#f5e0dc",  -- Warm pink-beige
  -- ["accent.flamingo"]  = "#f2cdcd",  -- Soft pink
  -- ["accent.pink"]      = "#f5c2e7",  -- Bright pink
  -- ["accent.mauve"]     = "#cba6f7",  -- Purple / violet
  -- ["accent.red"]       = "#f38ba8",  -- Error red
  -- ["accent.maroon"]    = "#eba0ac",  -- Muted red
  -- ["accent.peach"]     = "#fab387",  -- Orange
  -- ["accent.yellow"]    = "#f9e2af",  -- Warning yellow
  -- ["accent.green"]     = "#a6e3a1",  -- Success green
  -- ["accent.teal"]      = "#94e2d5",  -- Blue-green
  -- ["accent.sky"]       = "#89dceb",  -- Light blue
  -- ["accent.sapphire"]  = "#74c7ec",  -- Medium blue
  -- ["accent.blue"]      = "#89b4fa",  -- Primary blue
  -- ["accent.lavender"]  = "#b4befe",  -- Light purple

  ---------------------------------------------------------------------------
  -- SEMANTIC COLORS
  -- Meaning-based colors used throughout the UI.
  ---------------------------------------------------------------------------

  -- ["semantic.success"]   = "#a6e3a1",  -- Success messages, git clean
  -- ["semantic.warning"]   = "#f9e2af",  -- Warning messages
  -- ["semantic.error"]     = "#f38ba8",  -- Error messages, git conflicts
  -- ["semantic.info"]      = "#89b4fa",  -- Informational messages
  -- ["semantic.hint"]      = "#94e2d5",  -- Hints, suggestions
  -- ["semantic.debug"]     = "#cba6f7",  -- Debug output
  -- ["semantic.muted"]     = "#6c7086",  -- De-emphasized text
  -- ["semantic.highlight"] = "#f5c2e7",  -- Search highlights
  -- ["semantic.active"]    = "#89b4fa",  -- Active/focused elements
  -- ["semantic.inactive"]  = "#45475a",  -- Inactive/unfocused elements
  -- ["semantic.border"]    = "#313244",  -- Border lines, dividers

  ---------------------------------------------------------------------------
  -- UI COLORS — STATUS BAR
  -- Colors for the bottom/top status bar.
  ---------------------------------------------------------------------------

  -- ["ui.bar_bg"]          = "#11111b",  -- Bar background
  -- ["ui.bar_fg"]          = "#cdd6f4",  -- Bar foreground (text)
  -- ["ui.bar_active_bg"]   = "#313244",  -- Active segment background
  -- ["ui.bar_active_fg"]   = "#cdd6f4",  -- Active segment foreground
  -- ["ui.bar_inactive_bg"] = "#181825",  -- Inactive segment background
  -- ["ui.bar_inactive_fg"] = "#6c7086",  -- Inactive segment foreground

  ---------------------------------------------------------------------------
  -- UI COLORS — TAB BAR
  -- Colors for the tab bar and individual tabs.
  ---------------------------------------------------------------------------

  -- ["ui.tab_bg"]          = "#181825",  -- Tab bar background
  -- ["ui.tab_fg"]          = "#cdd6f4",  -- Tab bar default text
  -- ["ui.tab_active_bg"]   = "#313244",  -- Active tab background
  -- ["ui.tab_active_fg"]   = "#cdd6f4",  -- Active tab text
  -- ["ui.tab_hover_bg"]    = "#45475a",  -- Hovered tab background
  -- ["ui.tab_new_bg"]      = "#181825",  -- New tab button background
  -- ["ui.tab_new_fg"]      = "#6c7086",  -- New tab button text

  ---------------------------------------------------------------------------
  -- UI COLORS — CURSOR & SELECTION
  -- Cursor and text selection appearance.
  ---------------------------------------------------------------------------

  -- ["ui.cursor_bg"]       = "#f5e0dc",  -- Cursor background color
  -- ["ui.cursor_fg"]       = "#1e1e2e",  -- Cursor foreground (text under cursor)
  -- ["ui.selection_bg"]    = "#45475a",  -- Text selection background
  -- ["ui.selection_fg"]    = "#cdd6f4",  -- Text selection foreground

  ---------------------------------------------------------------------------
  -- UI COLORS — MISCELLANEOUS
  -- Splits, scrollbar, and visual effects.
  ---------------------------------------------------------------------------

  -- ["ui.split"]           = "#313244",  -- Pane split divider color
  ["ui.split"] = "#7aa2f7", -- TokyoNight blue accent for the split border
  -- ["ui.scrollbar"]       = "#45475a",  -- Scrollbar thumb color
  -- ["ui.visual_bell"]     = "#313244",  -- Visual bell flash color

  ---------------------------------------------------------------------------
  -- ANSI COLORS (0-7)
  -- Standard 8-color terminal palette.
  -- Order: black, red, green, yellow, blue, magenta, cyan, white
  ---------------------------------------------------------------------------

  -- ["ansi.1"] = "#45475a",   -- Color 0: Black
  -- ["ansi.2"] = "#f38ba8",   -- Color 1: Red
  -- ["ansi.3"] = "#a6e3a1",   -- Color 2: Green
  -- ["ansi.4"] = "#f9e2af",   -- Color 3: Yellow
  -- ["ansi.5"] = "#89b4fa",   -- Color 4: Blue
  -- ["ansi.6"] = "#f5c2e7",   -- Color 5: Magenta
  -- ["ansi.7"] = "#94e2d5",   -- Color 6: Cyan
  -- ["ansi.8"] = "#bac2de",   -- Color 7: White

  ---------------------------------------------------------------------------
  -- BRIGHT ANSI COLORS (8-15)
  -- Bright/bold variants of the 8-color palette.
  -- Order: bright black, bright red, ... bright white
  ---------------------------------------------------------------------------

  -- ["brights.1"] = "#585b70",   -- Color 8:  Bright Black
  -- ["brights.2"] = "#f38ba8",   -- Color 9:  Bright Red
  -- ["brights.3"] = "#a6e3a1",   -- Color 10: Bright Green
  -- ["brights.4"] = "#f9e2af",   -- Color 11: Bright Yellow
  -- ["brights.5"] = "#89b4fa",   -- Color 12: Bright Blue
  -- ["brights.6"] = "#f5c2e7",   -- Color 13: Bright Magenta
  -- ["brights.7"] = "#94e2d5",   -- Color 14: Bright Cyan
  -- ["brights.8"] = "#a6adc8",   -- Color 15: Bright White
}
