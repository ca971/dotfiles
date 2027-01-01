---@file lua/plugins/ui/bufferline/highlights.lua
---@description Catppuccin-inspired bufferline highlight groups (palette and builder).
---@module "plugins.ui.bufferline.highlights"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see plugins.ui.bufferline Bufferline spec consuming the highlight table

-- COLOR PALETTE
--
-- Catppuccin Mocha inspired palette — works well on dark themes.
-- Used exclusively for custom highlight groups below.
-- If using a Catppuccin colorscheme with bufferline integration,
-- these may be overridden by the theme — the ColorScheme autocmd
-- handles refresh in that case.
--
-- Reference: https://github.com/catppuccin/catppuccin

---@type table<string, string> Hex color codes for highlight groups
local palette = {
	-- ── Base tones ────────────────────────────────────────────────────
	bg_dark = "#11111b", -- crust
	bg = "#1e1e2e", -- base
	bg_light = "#181825", -- mantle
	surface0 = "#313244",
	surface1 = "#45475a",
	surface2 = "#585b70",
	overlay0 = "#6c7086",
	overlay1 = "#7f849c",

	-- ── Text tones ───────────────────────────────────────────────────
	text = "#cdd6f4",
	subtext0 = "#a6adc8",
	subtext1 = "#bac2de",

	-- ── Accent colors ────────────────────────────────────────────────
	red = "#f38ba8",
	peach = "#fab387",
	yellow = "#f9e2af",
	green = "#a6e3a1",
	teal = "#94e2d5",
	blue = "#89b4fa",
	lavender = "#b4befe",
	mauve = "#cba6f7",
	flamingo = "#f2cdcd",
	sapphire = "#74c7ec",
}

-- CUSTOM HIGHLIGHTS
--
-- 60+ highlight groups organized by UI element. Each group defines
-- three states: default (inactive), visible (visible but not focused),
-- and selected (active/focused tab).
--
-- Color mapping:
--   • Active tab:    bg=base,   fg=text,    bold
--   • Visible tab:   bg=mantle, fg=overlay1
--   • Inactive tab:  bg=mantle, fg=overlay0
--   • Indicators:    blue (active), surface1 (visible)
--   • Modified dot:  peach (accent)
--   • Close button:  red (selected), surface2 (inactive)
--   • Diagnostics:   red/yellow/sapphire/teal per severity
--   • Pick letters:  red bold
--   • Group labels:  blue bg with dark fg (inverted)

--- Build the complete highlights table for bufferline.setup().
---
--- Returns a table mapping highlight group names to their fg/bg/bold/italic
--- attributes. Groups are organized by UI element with three states each:
--- default (inactive), visible, and selected.
---@return table<string, table> highlights Bufferline highlight configuration
local function build_highlights()
	return {
		-- ── Fill (empty space between tabs and edges) ──────────────────
		fill = {
			bg = palette.bg_dark,
		},

		-- ── Tab bar background ────────────────────────────────────────
		background = {
			fg = palette.overlay0,
			bg = palette.bg_light,
		},

		-- ── Buffers (inactive / visible / selected) ───────────────────
		buffer_visible = {
			fg = palette.overlay1,
			bg = palette.bg_light,
		},
		buffer_selected = {
			fg = palette.text,
			bg = palette.bg,
			bold = true,
			italic = false,
		},

		-- ── Close button ──────────────────────────────────────────────
		close_button = {
			fg = palette.surface2,
			bg = palette.bg_light,
		},
		close_button_visible = {
			fg = palette.overlay0,
			bg = palette.bg_light,
		},
		close_button_selected = {
			fg = palette.red,
			bg = palette.bg,
		},

		-- ── Modified dot ──────────────────────────────────────────────
		modified = {
			fg = palette.surface2,
			bg = palette.bg_light,
		},
		modified_visible = {
			fg = palette.peach,
			bg = palette.bg_light,
		},
		modified_selected = {
			fg = palette.peach,
			bg = palette.bg,
		},

		-- ── Separators ────────────────────────────────────────────────
		separator = {
			fg = palette.bg_dark,
			bg = palette.bg_light,
		},
		separator_visible = {
			fg = palette.bg_dark,
			bg = palette.bg_light,
		},
		separator_selected = {
			fg = palette.bg_dark,
			bg = palette.bg,
		},

		-- ── Indicator (left bar on active tab) ────────────────────────
		indicator_visible = {
			fg = palette.surface1,
			bg = palette.bg_light,
		},
		indicator_selected = {
			fg = palette.blue,
			bg = palette.bg,
		},

		-- ── Tab numbers ───────────────────────────────────────────────
		numbers = {
			fg = palette.surface2,
			bg = palette.bg_light,
		},
		numbers_visible = {
			fg = palette.overlay0,
			bg = palette.bg_light,
		},
		numbers_selected = {
			fg = palette.blue,
			bg = palette.bg,
			bold = true,
		},

		-- ── Duplicate prefix ──────────────────────────────────────────
		duplicate = {
			fg = palette.surface2,
			bg = palette.bg_light,
			italic = true,
		},
		duplicate_visible = {
			fg = palette.overlay0,
			bg = palette.bg_light,
			italic = true,
		},
		duplicate_selected = {
			fg = palette.lavender,
			bg = palette.bg,
			italic = true,
		},

		-- ── Diagnostics (generic) ─────────────────────────────────────
		diagnostic = {
			fg = palette.surface2,
			bg = palette.bg_light,
		},
		diagnostic_visible = {
			fg = palette.overlay0,
			bg = palette.bg_light,
		},
		diagnostic_selected = {
			fg = palette.text,
			bg = palette.bg,
		},

		-- ── Diagnostics: Error (red) ──────────────────────────────────
		error = {
			fg = palette.surface2,
			bg = palette.bg_light,
		},
		error_visible = {
			fg = palette.red,
			bg = palette.bg_light,
		},
		error_selected = {
			fg = palette.red,
			bg = palette.bg,
			bold = true,
		},
		error_diagnostic = {
			fg = palette.surface2,
			bg = palette.bg_light,
		},
		error_diagnostic_visible = {
			fg = palette.red,
			bg = palette.bg_light,
		},
		error_diagnostic_selected = {
			fg = palette.red,
			bg = palette.bg,
		},

		-- ── Diagnostics: Warning (yellow) ─────────────────────────────
		warning = {
			fg = palette.surface2,
			bg = palette.bg_light,
		},
		warning_visible = {
			fg = palette.yellow,
			bg = palette.bg_light,
		},
		warning_selected = {
			fg = palette.yellow,
			bg = palette.bg,
			bold = true,
		},
		warning_diagnostic = {
			fg = palette.surface2,
			bg = palette.bg_light,
		},
		warning_diagnostic_visible = {
			fg = palette.yellow,
			bg = palette.bg_light,
		},
		warning_diagnostic_selected = {
			fg = palette.yellow,
			bg = palette.bg,
		},

		-- ── Diagnostics: Info (sapphire) ──────────────────────────────
		info = {
			fg = palette.surface2,
			bg = palette.bg_light,
		},
		info_visible = {
			fg = palette.sapphire,
			bg = palette.bg_light,
		},
		info_selected = {
			fg = palette.sapphire,
			bg = palette.bg,
		},
		info_diagnostic = {
			fg = palette.surface2,
			bg = palette.bg_light,
		},
		info_diagnostic_visible = {
			fg = palette.sapphire,
			bg = palette.bg_light,
		},
		info_diagnostic_selected = {
			fg = palette.sapphire,
			bg = palette.bg,
		},

		-- ── Diagnostics: Hint (teal) ──────────────────────────────────
		hint = {
			fg = palette.surface2,
			bg = palette.bg_light,
		},
		hint_visible = {
			fg = palette.teal,
			bg = palette.bg_light,
		},
		hint_selected = {
			fg = palette.teal,
			bg = palette.bg,
		},
		hint_diagnostic = {
			fg = palette.surface2,
			bg = palette.bg_light,
		},
		hint_diagnostic_visible = {
			fg = palette.teal,
			bg = palette.bg_light,
		},
		hint_diagnostic_selected = {
			fg = palette.teal,
			bg = palette.bg,
		},

		-- ── Pick letter ───────────────────────────────────────────────
		pick = {
			fg = palette.red,
			bg = palette.bg_light,
			bold = true,
		},
		pick_visible = {
			fg = palette.red,
			bg = palette.bg_light,
			bold = true,
		},
		pick_selected = {
			fg = palette.red,
			bg = palette.bg,
			bold = true,
		},

		-- ── Tab pages (right side) ────────────────────────────────────
		tab = {
			fg = palette.overlay0,
			bg = palette.bg_light,
		},
		tab_selected = {
			fg = palette.text,
			bg = palette.bg,
			bold = true,
		},
		tab_separator = {
			fg = palette.bg_dark,
			bg = palette.bg_light,
		},
		tab_separator_selected = {
			fg = palette.bg_dark,
			bg = palette.bg,
		},
		tab_close = {
			fg = palette.red,
			bg = palette.bg_light,
		},

		-- ── Truncation marker ─────────────────────────────────────────
		trunc_marker = {
			fg = palette.overlay0,
			bg = palette.bg_dark,
		},

		-- ── Offset (sidebar) ──────────────────────────────────────────
		offset_separator = {
			fg = palette.surface0,
			bg = palette.bg_dark,
		},

		-- ── Groups ────────────────────────────────────────────────────
		group_label = {
			fg = palette.bg_dark,
			bg = palette.blue,
			bold = true,
		},
		group_separator = {
			fg = palette.blue,
			bg = palette.bg_dark,
		},
	}
end

return { build = build_highlights }
