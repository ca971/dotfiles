---@file lua/config/colorscheme_manager/themes/classic.lua
---@description Classic and minimal theme definitions (VSCode, Night Owl, Nightfly, Zenbones, Yorumi, Gruvbox, Shadow).
---@module "config.colorscheme_manager.themes.classic"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12
---
---@see config.colorscheme_manager Theme manager consuming this registry

return {
	-- ── #20 VSCode — Dark+ / Light+ ─────────────────────────────────
	vscode = {
		module = "vscode",
		---@return string
		colorscheme_name = function()
			return "vscode"
		end,
		---@param _ string
		---@param _ boolean
		---@param background string "dark"|"light"
		pre_setup = function(_, _, background)
			vim.o.background = background or "dark"
		end,
		---@param _ string
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				transparent = transparent,
				italic_comments = true,
				underline_links = true,
				disable_nvimtree_bg = transparent,
				color_overrides = {},
				group_overrides = {},
			}
		end,
	},

	-- ── #21 Night Owl — Dark / Light ─────────────────────────────────
	["night-owl"] = {
		module = "night-owl",
		---@param style string "dark"|"light"
		---@return string
		colorscheme_name = function(style)
			if style == "light" then return "night-owl-light" end
			return "night-owl"
		end,
		---@param _ string
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				bold = true,
				italics = true,
				underline = true,
				undercurl = true,
				transparent_background = transparent,
			}
		end,
	},

	-- ── #22 Nightfly — Default (dark only) ───────────────────────────
	nightfly = {
		module = "nightfly",
		---@return string
		colorscheme_name = function()
			return "nightfly"
		end,
		---@param _ string (unused — single variant)
		---@param transparent boolean
		pre_setup = function(_, transparent)
			vim.g.nightflyTransparent = transparent
			vim.g.nightflyCursorColor = true
			vim.g.nightflyItalics = true
			vim.g.nightflyNormalFloat = true
			vim.g.nightflyTerminalColors = true
			vim.g.nightflyUndercurls = true
			vim.g.nightflyUnderlineMatchParen = false
			vim.g.nightflyVirtualTextColor = true
		end,
	},

	-- ── #23 Zenbones — Collection (requires lush.nvim) ───────────────
	zenbones = {
		module = "zenbones",
		deps = { "rktjmp/lush.nvim" },
		---@param style string Variant name from the zenbones family
		---@return string
		colorscheme_name = function(style)
			return (style ~= "" and style) or "zenbones"
		end,
		---@param style string
		---@param transparent boolean
		pre_setup = function(style, transparent)
			local base = (style ~= "" and style) or "zenbones"
			vim.g[base] = vim.tbl_extend("force", vim.g[base] or {}, {
				transparent_background = transparent,
				italic_comments = true,
				darken_noncurrent_window = false,
			})
		end,
	},

	-- ── #24 Yorumi — Yorumi / Abyss ─────────────────────────────────
	yorumi = {
		module = "yorumi",
		---@return string
		colorscheme_name = function()
			return "yorumi"
		end,
		---@param style string "yorumi"|"abyss"
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				transparent = transparent,
				style = (style ~= "" and style) or "yorumi",
			}
		end,
	},

	-- ── #25 Gruvbox (classic) — Dark / Light ─────────────────────────
	gruvbox = {
		module = "gruvbox",
		---@return string
		colorscheme_name = function()
			return "gruvbox"
		end,
		---@param _ string
		---@param _ boolean
		---@param background string "dark"|"light"
		pre_setup = function(_, _, background)
			vim.o.background = background or "dark"
		end,
		---@param style string contrast: "hard"|"soft"|""
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				terminal_colors = true,
				undercurl = true,
				underline = true,
				bold = true,
				italic = {
					strings = true,
					emphasis = true,
					comments = true,
					operators = false,
					folds = true,
				},
				strikethrough = true,
				invert_selection = false,
				invert_signs = false,
				invert_tabline = false,
				invert_intend_guides = false,
				inverse = true,
				contrast = (style ~= "" and style) or "",
				palette_overrides = {},
				overrides = {},
				dim_inactive = false,
				transparent_mode = transparent,
			}
		end,
	},

	-- ── #26 Shadow — Default (dark only, minimalist) ─────────────────
	shadow = {
		module = "shadow",
		---@return string
		colorscheme_name = function()
			return "shadow"
		end,
		---@param _ string (unused — single variant)
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				transparent = transparent,
			}
		end,
	},
}
