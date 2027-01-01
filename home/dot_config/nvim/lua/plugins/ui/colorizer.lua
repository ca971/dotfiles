---@file lua/plugins/ui/colorizer.lua
---@description Global inline color preview for every filetype (hex, rgb/rgba, hsl/hsla, hwb, lab, lch, oklch, names, xterm, ...)
---@module "plugins.ui.colorizer"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings              Plugin enable/disable guard
---@see langs.css                  CSS/SCSS/Less tooling and ccc.nvim color picker
---@see langs.tailwind             Tailwind color hints and LSP integration
---
-- GUARD

local settings = require("core.settings")
if not settings:is_plugin_enabled("colorizer") then return {} end

--- Return true when a byte position belongs to a comment.
---
--- Uses Vim's syntax engine first (works for CSS, TOML, YAML, shell,
--- tmux/conf, etc.), then Treesitter for buffers that have no syntax group
--- or use a comment node that the syntax engine does not expose.
---@param bufnr integer
---@param line_nr integer 0-based line number from the colorizer hook
---@param col integer 1-based byte column from the colorizer hook
---@return boolean
local function is_comment(bufnr, line_nr, col)
	local ok_syn, syn = pcall(vim.fn.synID, line_nr + 1, col, 1)
	if ok_syn and syn ~= 0 then
		local name = vim.fn.synIDattr(syn, "name") or ""
		if name:lower():find("comment", 1, true) then return true end
	end

	local ok_parser, parser = pcall(vim.treesitter.get_parser, bufnr)
	if not ok_parser or not parser then return false end
	local ok_parse, trees = pcall(function()
		return parser:parse()
	end)
	local tree = ok_parse and trees and trees[1]
	local root = tree and tree:root()
	if not root then return false end

	local byte_col = math.max(col - 1, 0)
	local node = root:named_descendant_for_range(line_nr, byte_col, line_nr, byte_col)
	while node do
		local node_type = node:type():lower()
		if node_type:find("comment", 1, true) then return true end
		node = node:parent()
	end
	return false
end

-- LAZY.NVIM PLUGIN SPEC
--
-- One global highlighter for every buffer: tmux.conf, starship.toml, YAML,
-- JSON, shell, Lua, Nix, Git config, Markdown, CSS/HTML/JS/TS and anything
-- else containing a color code. The structured `options` shape is the
-- current nvim-colorizer API; `filetypes = { "*" }` removes the old CSS-only
-- restriction. ccc.nvim remains available for picker/conversion commands
-- (its own highlighter is disabled in langs/css.lua to avoid double extmarks).
return {
	{
		"catgoose/nvim-colorizer.lua",
		event = { "BufReadPre", "BufNewFile" },
		opts = {
			filetypes = { "*" },
			options = {
				parsers = {
					names = { enable = true },
					hex = {
						default = true,
						rgb = true,
						rgba = true,
						rrggbb = true,
						rrggbbaa = true,
						hash_aarrggbb = true,
						aarrggbb = true,
					},
					rgb = { enable = true },
					hsl = { enable = true },
					oklch = { enable = true },
					hwb = { enable = true },
					lab = { enable = true },
					lch = { enable = true },
					css_color = { enable = true },
					xterm = { enable = true },
					ls_colors = { enable = true },
					css_var = { enable = true },
					css_var_rgb = { enable = true },
					hsluv = { enable = true },
					xcolor = { enable = true },
					tailwind = { enable = true },
					sass = { enable = true },
				},
				display = {
					mode = "background",
				},
				always_update = true,
				hooks = {
					should_highlight_color = function(_, _, ctx)
						return not is_comment(ctx.bufnr, ctx.line_nr, ctx.col)
					end,
				},
			},
		},
	},
}
