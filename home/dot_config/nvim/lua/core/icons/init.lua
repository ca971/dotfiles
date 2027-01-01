---@file lua/core/icons.lua
---@description Icons — centralized icon definitions for the entire configuration
---@module "core.icons"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.platform Platform reads icons for OS display and :SystemInfo
---@see core.settings Settings references icons for UI rendering decisions
---@see plugins.ui.lualine Statusline icons (diagnostics, git, mode)
---@see plugins.ui.bufferline Buffer tab icons (file, modified, close)
---@see plugins.code.cmp Completion menu kind icons
---@see plugins.code.lsp LSP diagnostics signs
---@see plugins.code.dap DAP breakpoint and control icons
---@see plugins.editor.neo-tree File explorer icons (tree, folders, git status)
---@see plugins.ui.snacks        Picker prompt and selection icons
---@see plugins.editor.which-key Keymap group icons
---
-- MODULE DEFINITION

---@class Icons
---@field diagnostics table<string, string> LSP diagnostic severity icons (Error, Warn, Hint, Info)
---@field git table<string, string> Git status and operation icons (Branch, Added, Modified, etc.)
---@field kinds table<string, string> LSP CompletionItemKind icons (mirrors LSP enum names exactly)
---@field ui table<string, string> General UI elements (arrows, buttons, indicators, actions)
---@field type table<string, string> Data structure type icons (Array, Boolean, Object, etc.)
---@field documents table<string, string> File and folder operation icons (find, export, import)
---@field file table<string, string> Filetype-specific icons (json, yaml, markdown, etc.)
---@field dev table<string, string> Development tool and cloud service icons (Docker, K8s, CI/CD)
---@field tree table<string, string> Tree view indent guide characters (vertical, branch, last)
---@field arrows table<string, string> Directional arrow variants (chevrons, bold, small, double)
---@field powerline table<string, string> Powerline-style separator glyphs (hard, thin, round, slant)
---@field separator table<string, string> Section and statusline separators (hard, soft, flame, pixel)
---@field borders table<string, string[]> Float/window border character sets (Neovim 8-element format)
---@field dap table<string, string> Debug Adapter Protocol icons (breakpoints, controls, stepping)
---@field misc table<string, string> Miscellaneous icons (AI, Neovim, Treesitter, etc.)
---@field os table<string, string> Operating system logo icons (Mac, Linux distros, Windows, BSD)
---@field app table<string, string> Application, shell, and package manager icons
---@field status table<string, string> System status indicators (battery, network, volume, etc.)
---@field lang table<string, string> Programming language icons keyed by lowercase language name

-- The icon tables are split into four submodules to keep each file
-- well below the 800-line limit. `require("core.icons")` still returns
-- one merged table, so callers and the `Icons` type are unchanged.

local groups = {
	require("core.icons.core"),
	require("core.icons.dev"),
	require("core.icons.os"),
	require("core.icons.lang"),
}

local M = {}
for _, group in ipairs(groups) do
	M = vim.tbl_deep_extend("force", M, group)
end

return M
