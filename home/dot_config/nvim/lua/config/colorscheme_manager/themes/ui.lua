---@file lua/config/colorscheme_manager/themes/ui.lua
---@description Core UI theme definitions (Catppuccin, TokyoNight, Rose Pine, Kanagawa, Gruvbox Material, Everforest, Nord, OneDark, Nightfox, Solarized Osaka).
---@module "config.colorscheme_manager.themes.ui"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12
---
---@see config.colorscheme_manager Theme manager consuming this registry

return {
	-- ── #1 Catppuccin — Latte / Frappe / Macchiato / Mocha ───────────
	catppuccin = {
		module = "catppuccin",
		---@param style string "latte"|"frappe"|"macchiato"|"mocha"
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				flavour = (style ~= "" and style) or "mocha",
				transparent_background = transparent,
				term_colors = true,
				dim_inactive = { enabled = false, shade = "dark", percentage = 0.15 },
				styles = {
					comments = { "italic" },
					conditionals = { "italic" },
					keywords = { "bold" },
					functions = {},
					strings = {},
					variables = {},
				},
				integrations = {
					aerial = true,
					bufferline = true,
					cmp = true,
					dashboard = true,
					diffview = true,
					flash = true,
					gitsigns = true,
					lsp_trouble = true,
					mason = true,
					mini = { enabled = true, indentscope_color = "lavender" },
					native_lsp = {
						enabled = true,
						underlines = {
							errors = { "undercurl" },
							hints = { "undercurl" },
							warnings = { "undercurl" },
							information = { "undercurl" },
						},
					},
					neotree = true,
					notify = true,
					semantic_tokens = true,
					snacks = true,
					treesitter = true,
					treesitter_context = true,
					which_key = true,
				},
			}
		end,
	},

	-- ── #2 Tokyo Night — Night / Storm / Moon / Day ──────────────────
	tokyonight = {
		module = "tokyonight",
		---@param style string "night"|"storm"|"moon"|"day"
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				style = (style ~= "" and style) or "storm",
				transparent = transparent,
				terminal_colors = true,
				dim_inactive = false,
				lualine_bold = true,
				styles = {
					comments = { italic = true },
					keywords = { italic = true },
					functions = {},
					variables = {},
					sidebars = transparent and "transparent" or "dark",
					floats = transparent and "transparent" or "dark",
				},
				on_highlights = function(hl, c)
					hl.CursorLineNr = { fg = c.orange, bold = true }
				end,
			}
		end,
	},

	-- ── #3 Rose Pine — Main / Moon / Dawn ────────────────────────────
	["rose-pine"] = {
		module = "rose-pine",
		---@param style string "main"|"moon"|"dawn"
		---@return string
		colorscheme_name = function(style)
			if style ~= "" and style ~= "main" then return "rose-pine-" .. style end
			return "rose-pine"
		end,
		---@param style string
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				variant = (style ~= "" and style) or "auto",
				dark_variant = "main",
				dim_inactive_windows = false,
				extend_background_behind_borders = true,
				styles = {
					bold = true,
					italic = true,
					transparency = transparent,
				},
				highlight_groups = {
					CursorLineNr = { fg = "gold", bold = true },
					StatusLine = { fg = "love", bg = "love", blend = 10 },
				},
			}
		end,
	},

	-- ── #4 Kanagawa — Wave / Dragon / Lotus ──────────────────────────
	kanagawa = {
		module = "kanagawa",
		---@param style string "wave"|"dragon"|"lotus"
		---@return string
		colorscheme_name = function(style)
			if style ~= "" then return "kanagawa-" .. style end
			return "kanagawa"
		end,
		---@param style string
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				compile = false,
				undercurl = true,
				commentStyle = { italic = true },
				functionStyle = {},
				keywordStyle = { italic = true },
				statementStyle = { bold = true },
				typeStyle = {},
				transparent = transparent,
				dimInactive = false,
				terminalColors = true,
				theme = (style ~= "" and style) or "wave",
				colors = { theme = {} },
				overrides = function()
					return {}
				end,
			}
		end,
	},

	-- ── #5 Gruvbox Material — Hard/Medium/Soft × Dark/Light ──────────
	["gruvbox-material"] = {
		module = "gruvbox-material",
		---@return string
		colorscheme_name = function()
			return "gruvbox-material"
		end,
		---@param style string "hard"|"medium"|"soft"
		---@param transparent boolean
		---@param background string "dark"|"light"
		---@param variant string "material"|"mix"|"original"
		pre_setup = function(style, transparent, background, variant)
			vim.o.background = background or "dark"
			vim.g.gruvbox_material_background = (style ~= "" and style) or "medium"
			vim.g.gruvbox_material_foreground = (variant ~= "" and variant) or "material"
			vim.g.gruvbox_material_enable_bold = 1
			vim.g.gruvbox_material_enable_italic = 1
			vim.g.gruvbox_material_cursor = "auto"
			vim.g.gruvbox_material_transparent_background = transparent and 2 or 0
			vim.g.gruvbox_material_dim_inactive_windows = 0
			vim.g.gruvbox_material_visual = "grey"
			vim.g.gruvbox_material_diagnostic_text_highlight = 1
			vim.g.gruvbox_material_diagnostic_line_highlight = 1
			vim.g.gruvbox_material_diagnostic_virtual_text = "colored"
			vim.g.gruvbox_material_better_performance = 1
		end,
	},

	-- ── #6 Everforest — Hard/Medium/Soft × Dark/Light ────────────────
	everforest = {
		module = "everforest",
		---@return string
		colorscheme_name = function()
			return "everforest"
		end,
		---@param style string "hard"|"medium"|"soft"
		---@param transparent boolean
		---@param background string "dark"|"light"
		pre_setup = function(style, transparent, background)
			vim.o.background = background or "dark"
			vim.g.everforest_background = (style ~= "" and style) or "medium"
			vim.g.everforest_enable_italic = 1
			vim.g.everforest_cursor = "auto"
			vim.g.everforest_transparent_background = transparent and 2 or 0
			vim.g.everforest_dim_inactive_windows = 0
			vim.g.everforest_diagnostic_text_highlight = 1
			vim.g.everforest_diagnostic_line_highlight = 1
			vim.g.everforest_diagnostic_virtual_text = "colored"
			vim.g.everforest_better_performance = 1
		end,
	},

	-- ── #7 Nord — Default (dark only) ────────────────────────────────
	nord = {
		module = "nord",
		---@param _ string (unused — single variant)
		---@param transparent boolean
		pre_setup = function(_, transparent)
			vim.g.nord_contrast = true
			vim.g.nord_borders = true
			vim.g.nord_disable_background = transparent
			vim.g.nord_italic = true
			vim.g.nord_uniform_diff_background = true
			vim.g.nord_bold = true
		end,
		---@return table
		setup = function()
			return {}
		end,
	},

	-- ── #8 OneDark Pro — Onedark / Onelight / Vivid / Dark ──────────
	["onedark-pro"] = {
		module = "onedarkpro",
		---@param style string "onedark"|"onelight"|"onedark_vivid"|"onedark_dark"
		---@return string
		colorscheme_name = function(style)
			return (style ~= "" and style) or "onedark"
		end,
		---@param style string
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				colors = {},
				highlights = {},
				styles = {
					types = "NONE",
					methods = "NONE",
					numbers = "NONE",
					strings = "NONE",
					comments = "italic",
					keywords = "bold,italic",
					constants = "NONE",
					functions = "NONE",
					operators = "NONE",
					variables = "NONE",
					parameters = "NONE",
					conditionals = "italic",
					virtual_text = "NONE",
				},
				options = {
					cursorline = true,
					transparency = transparent,
					lualine_transparency = false,
					highlight_inactive_windows = false,
				},
			}
		end,
	},

	-- ── #9 Nightfox — Nightfox/Dayfox/Dawnfox/Duskfox/etc. ──────────
	nightfox = {
		module = "nightfox",
		---@param style string "nightfox"|"dayfox"|"dawnfox"|"duskfox"|"nordfox"|"terafox"|"carbonfox"
		---@return string
		colorscheme_name = function(style)
			return (style ~= "" and style) or "nightfox"
		end,
		---@param style string
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				options = {
					compile_path = vim.fn.stdpath("cache") .. "/nightfox",
					compile_file_suffix = "_compiled",
					transparent = transparent,
					terminal_colors = true,
					dim_inactive = false,
					module_default = true,
					styles = {
						comments = "italic",
						conditionals = "NONE",
						constants = "NONE",
						functions = "NONE",
						keywords = "bold",
						numbers = "NONE",
						operators = "NONE",
						strings = "NONE",
						types = "italic,bold",
						variables = "NONE",
					},
					inverse = {
						match_paren = false,
						visual = false,
						search = true,
					},
				},
				palettes = {},
				specs = {},
				groups = {},
			}
		end,
	},

	-- ── #10 Solarized Osaka — Dark / Light ───────────────────────────
	["solarized-osaka"] = {
		module = "solarized-osaka",
		---@param _ string (unused — controlled by vim.o.background)
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				transparent = transparent,
				terminal_colors = true,
				dim_inactive = false,
				lualine_bold = true,
				styles = {
					comments = { italic = true },
					keywords = { italic = true },
					functions = {},
					variables = {},
					sidebars = transparent and "transparent" or "dark",
					floats = transparent and "transparent" or "dark",
				},
				sidebars = { "qf", "help", "terminal", "packer" },
				day_brightness = 0.3,
				on_highlights = function() end,
			}
		end,
	},
}
