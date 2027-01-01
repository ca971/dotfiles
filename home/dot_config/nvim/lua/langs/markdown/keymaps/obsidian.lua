---@file lua/langs/markdown/keymaps/obsidian.lua
---@description Markdown Obsidian vault keymaps (obsidian.nvim integration).
---@module "langs.markdown.keymaps.obsidian"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12
---
---@see langs.markdown Markdown language module
---@see core.keymaps Buffer-local keymap registration API

local keys = require("core.keymaps")
local icons = require("core.icons")

---@type string Markdown Nerd Font icon (trailing whitespace stripped)
local md_icon = icons.lang.markdown:gsub("%s+$", "")

-- KEYMAPS — OBSIDIAN
--
-- Obsidian vault operations via obsidian.nvim.
-- Degrades gracefully when outside a vault (no .obsidian directory).

--- Open an action picker for all Obsidian vault operations.
---
--- Presents common Obsidian operations via `vim.ui.select()`:
--- Quick Switch, Search, New Note, Daily Notes, Backlinks,
--- Templates, Tags, TOC, Rename, Paste Image, Workspace.
---
--- Degrades gracefully when obsidian.nvim is not loaded
--- (outside a vault or plugin not installed).
keys.lang_map("markdown", "n", "<leader>lO", function()
	if vim.fn.exists(":ObsidianQuickSwitch") ~= 2 then
		vim.notify("Obsidian not available (not in a vault?)", vim.log.levels.INFO, { title = "Markdown" })
		return
	end

	---@type { name: string, cmd: string }[]
	local actions = {
		{ name = "Quick Switch", cmd = "ObsidianQuickSwitch" },
		{ name = "Search Vault", cmd = "ObsidianSearch" },
		{ name = "New Note", cmd = "ObsidianNew" },
		{ name = "Today's Note", cmd = "ObsidianToday" },
		{ name = "Yesterday's Note", cmd = "ObsidianYesterday" },
		{ name = "Backlinks", cmd = "ObsidianBacklinks" },
		{ name = "Insert Template", cmd = "ObsidianTemplate" },
		{ name = "Tags", cmd = "ObsidianTags" },
		{ name = "Table of Contents", cmd = "ObsidianTOC" },
		{ name = "Rename Note", cmd = "ObsidianRename" },
		{ name = "Paste Image", cmd = "ObsidianPasteImg" },
		{ name = "Workspace", cmd = "ObsidianWorkspace" },
	}

	vim.ui.select(
		vim.tbl_map(function(a)
			return a.name
		end, actions),
		{ prompt = md_icon .. " Obsidian:" },
		function(_, idx)
			if idx then vim.cmd(actions[idx].cmd) end
		end
	)
end, { desc = md_icon .. " Obsidian actions" })

-- KEYMAPS — DOCUMENTATION
--
-- Quick access to the Markdown Guide cheat sheet.

--- Open Markdown syntax cheat sheet in the browser.
---
--- Opens the Markdown Guide cheat sheet page which covers all
--- common syntax: headings, emphasis, lists, links, images,
--- code blocks, tables, footnotes, and more.
keys.lang_map("markdown", "n", "<leader>lh", function()
	vim.ui.open("https://www.markdownguide.org/cheat-sheet/")
end, { desc = icons.ui.Note .. " Markdown cheat sheet" })

-- KEYMAPS — MKDNFLOW SUB-GROUP
--
-- Register <leader>lm as a visible sub-group in which-key.
-- The empty function acts as a group placeholder; which-key
-- intercepts the prefix and shows the sub-menu before the
-- timeout fires. Actual mappings are set by mkdnflow.nvim.

--- Mkdnflow sub-group placeholder for which-key.
keys.lang_map("markdown", "n", "<leader>lm", function() end, {
	desc = md_icon .. " Mkdnflow",
})

--- Insert row/col sub-group placeholder for which-key.
keys.lang_map("markdown", "n", "<leader>lmi", function() end, {
	desc = icons.ui.Plus .. " Insert row/col",
})

return {}
