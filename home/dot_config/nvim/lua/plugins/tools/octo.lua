---@file lua/plugins/tools/octo.lua
---@description Octo — GitHub issues, pull requests and discussions in Neovim (needs gh auth)
---@module "plugins.tools.octo"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12-28
---
---@see core.settings Settings singleton (plugins.octo.enabled, has_feature("dev"))
---@see core.keymaps Which-key group <leader>o
---
---@see https://github.com/pwntester/octo.nvim
---
local settings = require("core.settings")
if not settings:is_plugin_enabled("octo") then return {} end
if not settings:has_feature("dev") then return {} end

---@type lazy.PluginSpec
return {
	"pwntester/octo.nvim",
	cmd = "Octo",
	opts = {
		picker = "telescope",
		enable_builtin = true,
	},
	dependencies = {
		"nvim-lua/plenary.nvim",
		"nvim-telescope/telescope.nvim",
		{ "nvim-tree/nvim-web-devicons", optional = true },
	},
	keys = {
		{ "<leader>oi", "<cmd>Octo issue list<cr>", desc = "Octo: GitHub issues" },
		{ "<leader>op", "<cmd>Octo pr list<cr>", desc = "Octo: GitHub pull requests" },
		{ "<leader>od", "<cmd>Octo discussion list<cr>", desc = "Octo: GitHub discussions" },
		{ "<leader>on", "<cmd>Octo notification list<cr>", desc = "Octo: GitHub notifications" },
		{ "<leader>os", "<cmd>Octo search<cr>", desc = "Octo: GitHub search" },
	},
}
