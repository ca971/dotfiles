---@file lua/plugins/editor/undotree.lua
---@description Undotree — visual undo history browser
---@module "plugins.editor.undotree"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12-28
---
---@see core.settings Settings singleton (plugins.undotree.enabled)
---@see core.icons Icon provider (keymap description)
---
---@see https://github.com/mbbill/undotree
---
local settings = require("core.settings")
if not settings:is_plugin_enabled("undotree") then return {} end

local icons_ok, icons = pcall(require, "core.icons")
local history_icon = (icons_ok and icons.ui and icons.ui.History) or ""

---@type lazy.PluginSpec
return {
	"mbbill/undotree",
	cmd = { "UndotreeToggle", "UndotreeShow", "UndotreeHide", "UndotreeFocus", "UndotreePersistUndo" },
	keys = {
		{ "<leader>uU", "<cmd>UndotreeToggle<CR>", desc = history_icon .. " Undotree (undo history)" },
	},
	init = function()
		vim.g.undotree_WindowLayout = 2
		vim.g.undotree_SplitWidth = 30
		vim.g.undotree_SetFocusWhenToggle = 1
	end,
}
