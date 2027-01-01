---@file lua/langs/git.lua
---@description Git filetypes — treesitter & buffer-local keymaps for commit, rebase, config
---@module "langs.git"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings            Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps             Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons               Shared icon definitions for UI consistency
---@see langs.python             Python language support (same architecture)
---@see langs.docker             Docker language support (same architecture)
---
-- GUARD
--
-- Early return if Git filetype support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("git") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

---@type string Git Nerd Font icon (trailing whitespace stripped)
local git_icon = icons.lang.git:gsub("%s+$", "")

-- WHICH-KEY GROUPS
--
-- Registers the <leader>l group label for each Git filetype.
-- Each group is buffer-local and only visible in its respective filetype.

keys.lang_group("gitcommit", "Git Commit", git_icon)
keys.lang_group("gitrebase", "Git Rebase", git_icon)
keys.lang_group("gitconfig", "Git Config", git_icon)

require("langs.git.keymaps")

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations.
--
-- Loading strategy:
-- │ Plugin                                 │ How it lazy-loads for Git                    │
-- │ nvim-treesitter                        │ opts merge (git parsers added)               │
--
-- NOTE: Git filetypes do not use LSP, formatter, linter, or DAP.
-- All intelligence is provided by Neovim built-ins, treesitter parsers,
-- and the buffer-local keymaps defined above.

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for Git filetypes
return {
	-- ── TREESITTER PARSERS ─────────────────────────────────────────────────
	-- git_config:     syntax highlighting for gitconfig files
	-- git_rebase:     syntax highlighting for interactive rebase
	-- gitcommit:      syntax highlighting for commit messages
	-- gitignore:      syntax highlighting for .gitignore
	-- gitattributes:  syntax highlighting for .gitattributes
	-- diff:           syntax highlighting for diff/patch output
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"git_config",
				"git_rebase",
				"gitcommit",
				"gitignore",
				"gitattributes",
				"diff",
			},
		},
	},
}
