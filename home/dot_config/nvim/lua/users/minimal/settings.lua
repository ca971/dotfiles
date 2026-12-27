---@file lua/users/minimal/settings.lua
---@description Minimal host profile — lightweight, terminal-first editing defaults.
---@module "users.minimal.settings"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.profiles
---@see core.settings

---@type NvimEnterpriseSettings
return {
	ui = {
		colorscheme = "habamax",
		animations = false,
		transparent_background = false,
	},

	editor = {
		relative_number = false,
		cursor_column = false,
	},

	languages = {
		enabled = {
			"git",
			"json",
			"lua",
			"markdown",
			"sh",
			"vim",
			"yaml",
		},
	},

	lsp = {
		auto_install = false,
	},

	lazyvim_extras = {
		enabled = false,
	},

	plugins = {
		dashboard = { enabled = false },
		noice = { enabled = false },
		dressing = { enabled = false },
		indent_blankline = { enabled = false },
		no_neck_pain = { enabled = false },
		presenting = { enabled = false },
		oil = { enabled = false },
		harpoon = { enabled = false },
		neo_tree = { enabled = false },
		which_key = { enabled = false },
		todo_comments = { enabled = false },
		trouble = { enabled = false },
		diffview = { enabled = false },
		grug_far = { enabled = false },
		dap = { enabled = false },
		toggleterm = { enabled = false },
		persistence = { enabled = false },
		project = { enabled = false },
		lazygit = { enabled = false },
	},
}
