---@file lua/config/colorscheme_manager/themes/extra.lua
---@description Additional theme definitions (Dracula, GitHub, Monokai Pro, Cyberdream, Material, Bamboo, Oxocarbon, Melange, Fluoromachine).
---@module "config.colorscheme_manager.themes.extra"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12
---
---@see config.colorscheme_manager Theme manager consuming this registry

return {
	-- ── #11 Dracula — Default / Soft ─────────────────────────────────
	dracula = {
		module = "dracula",
		---@param style string "dracula"|"dracula-soft"|"soft"
		---@return string
		colorscheme_name = function(style)
			if style == "soft" or style == "dracula-soft" then return "dracula-soft" end
			return "dracula"
		end,
		---@param _ string
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				transparent_bg = transparent,
				show_end_of_buffer = true,
				lualine_bg_color = nil,
				italic_comment = true,
				overrides = {},
			}
		end,
	},

	-- ── #12 GitHub Theme — github_dark_* / github_light_* ────────────
	["github-theme"] = {
		module = "github-theme",
		---@param style string One of the github_ variants
		---@return string
		colorscheme_name = function(style)
			if style ~= "" then
				if not style:match("^github_") then return "github_" .. style end
				return style
			end
			return "github_dark"
		end,
		---@param _ string
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				options = {
					compile_path = vim.fn.stdpath("cache") .. "/github-theme",
					compile_file_suffix = "_compiled",
					hide_end_of_buffer = true,
					hide_nc_statusline = true,
					transparent = transparent,
					terminal_colors = true,
					dim_inactive = false,
					module_default = true,
					styles = {
						comments = "italic",
						functions = "NONE",
						keywords = "bold",
						variables = "NONE",
						conditionals = "NONE",
						constants = "NONE",
						numbers = "NONE",
						operators = "NONE",
						strings = "NONE",
						types = "NONE",
					},
					inverse = {
						match_paren = false,
						visual = false,
						search = false,
					},
					darken = {
						floats = false,
						sidebars = {
							enable = true,
							list = {},
						},
					},
				},
				palettes = {},
				specs = {},
				groups = {},
			}
		end,
	},

	-- ── #13 Monokai Pro — Classic/Octagon/Pro/Machine/etc. ───────────
	["monokai-pro"] = {
		module = "monokai",
		---@return string
		colorscheme_name = function()
			return "monokai"
		end,
		---@param _ string
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				transparent_background = transparent,
				terminal_colors = true,
				devicons = true,
				italic_comments = true,
			}
		end,
	},

	-- ── #14 Cyberdream — Dark / Light ────────────────────────────────
	cyberdream = {
		module = "cyberdream",
		---@param style string "dark"|"light"
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			local is_light = (style == "light")
			return {
				transparent = transparent,
				italic_comments = true,
				hide_fillchars = false,
				terminal_colors = true,
				theme = {
					variant = is_light and "light" or "default",
				},
			}
		end,
	},

	-- ── #15 Material — Darker/Lighter/Oceanic/Palenight/Deep Ocean ───
	material = {
		module = "material",
		---@return string
		colorscheme_name = function()
			return "material"
		end,
		---@param style string "darker"|"lighter"|"oceanic"|"palenight"|"deep ocean"
		pre_setup = function(style)
			vim.g.material_style = (style ~= "" and style) or "deep ocean"
		end,
		---@param _ string
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				contrast = {
					terminal = false,
					sidebars = false,
					floating_windows = false,
					cursor_line = false,
					non_current_windows = false,
					filetypes = {},
				},
				styles = {
					comments = { italic = true },
					strings = {},
					keywords = { bold = true },
					functions = {},
					variables = {},
					operators = {},
					types = {},
				},
				plugins = {
					"dap",
					"dashboard",
					"gitsigns",
					"mini",
					"neotree",
					"nvim-cmp",
					"mini.icons",
					"trouble",
					"which-key",
				},
				disable = {
					colored_cursor = false,
					borders = false,
					background = transparent,
					term_colors = false,
					eob_lines = false,
				},
				lualine_style = "default",
			}
		end,
	},

	-- ── #16 Bamboo — Vulgaris / Multiplex / Light ────────────────────
	bamboo = {
		module = "bamboo",
		---@param style string "vulgaris"|"multiplex"|"light"
		---@return string
		colorscheme_name = function(style)
			if style ~= "" and style ~= "vulgaris" then return "bamboo-" .. style end
			return "bamboo"
		end,
		---@param style string
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				style = (style ~= "" and style) or "vulgaris",
				transparent = transparent,
				dim_inactive = false,
				term_colors = true,
				ending_tildes = false,
				code_style = {
					comments = { italic = true },
					conditionals = { italic = true },
					keywords = {},
					functions = {},
					namespaces = { italic = true },
					parameters = { italic = true },
					strings = {},
					variables = {},
				},
				lualine = { transparent = transparent },
				diagnostics = {
					darker = true,
					undercurl = true,
					background = true,
				},
			}
		end,
	},

	-- ── #17 Oxocarbon — Dark / Light (IBM Carbon) ────────────────────
	oxocarbon = {
		module = "oxocarbon",
		---@return string
		colorscheme_name = function()
			return "oxocarbon"
		end,
		---@param _ string (unused)
		---@param _ boolean (unused)
		---@param background string "dark"|"light"
		pre_setup = function(_, _, background)
			vim.o.background = background or "dark"
		end,
	},

	-- ── #18 Melange — Dark / Light ───────────────────────────────────
	melange = {
		module = "melange",
		---@return string
		colorscheme_name = function()
			return "melange"
		end,
		---@param _ string (unused)
		---@param _ boolean (unused)
		---@param background string "dark"|"light"
		pre_setup = function(_, _, background)
			vim.o.background = background or "dark"
		end,
	},

	-- ── #19 Fluoromachine — Fluoromachine / Retrowave / Delta ────────
	fluoromachine = {
		module = "fluoromachine",
		---@param style string "fluoromachine"|"retrowave"|"delta"
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				glow = true,
				brightness = 0.05,
				theme = (style ~= "" and style) or "fluoromachine",
				transparent = transparent and "full" or false,
			}
		end,
	},
}
