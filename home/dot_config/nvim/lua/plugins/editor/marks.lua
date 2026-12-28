---@file lua/plugins/editor/marks.lua
---@description marks.nvim — view, set and cycle Vim marks with signs and loclist/quickfix lists
---@module "plugins.editor.marks"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12-28
---
---@see core.settings Settings singleton (plugins.marks.enabled)
---
---@see https://github.com/chentoast/marks.nvim
---
local settings = require("core.settings")
if not settings:is_plugin_enabled("marks") then return {} end

---@type lazy.PluginSpec
return {
	"chentoast/marks.nvim",
	event = "VeryLazy",
	opts = {
		-- Default mappings: mx (set), m, (next), m; (toggle), dmx (delete),
		-- m] / m[ (next/prev), m: (preview), m0-9 (bookmarks).
		default_mappings = true,
		builtin_marks = { ".", "<", ">", "^" },
		refresh_interval = 250,
	},
}
