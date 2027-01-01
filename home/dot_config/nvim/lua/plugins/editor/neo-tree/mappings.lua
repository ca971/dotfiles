---@file lua/plugins/editor/neo-tree/mappings.lua
---@description Neo-tree window key mappings (navigation, file ops, pickers, git, sort).
---@module "plugins.editor.neo-tree.mappings"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2027-01-01
---
---@see plugins.editor.neo-tree Neo-tree spec consuming these mappings
---@see plugins.editor.neo-tree.actions Custom Neo-tree actions used by the mappings
local actions = require("plugins.editor.neo-tree.actions")
local trash_delete = actions.trash_delete
local copy_path = actions.copy_path
local copy_file_content = actions.copy_file_content
local system_open = actions.system_open
local diff_file = actions.diff_file
local file_info_popup = actions.file_info_popup
local toggle_executable = actions.toggle_executable
local open_terminal_here = actions.open_terminal_here
local picker_find_in_dir = actions.picker_find_in_dir
local picker_grep_in_dir = actions.picker_grep_in_dir
local git_log_file = actions.git_log_file

return {
	-- ── Navigation ───────────────────────────────────
	["<space>"] = "none",
	["<cr>"] = "open",
	["o"] = "open",
	["<2-LeftMouse>"] = "open",
	["l"] = "open",
	["h"] = "close_node",
	["<esc>"] = "cancel",

	-- ── Open modes ───────────────────────────────────
	["s"] = "open_split",
	["v"] = "open_vsplit",
	["t"] = "open_tabnew",
	["w"] = "open_with_window_picker",

	-- ── Preview ──────────────────────────────────────
	["P"] = { "toggle_preview", config = { use_float = true, use_image_nvim = true } },
	["<tab>"] = function(state)
		local node = state.tree:get_node()
		if require("neo-tree.utils").is_expandable(node) then
			state.commands["toggle_node"](state)
		else
			state.commands["toggle_preview"](state)
			vim.cmd("Neotree reveal")
		end
	end,

	-- ── Window focus ─────────────────────────────────
	["<C-h>"] = function()
		vim.cmd("wincmd h")
	end,
	["<C-l>"] = function()
		vim.cmd("wincmd l")
	end,

	-- ── Tree manipulation ────────────────────────────
	["a"] = { "add", config = { show_path = "relative" } },
	["A"] = { "add_directory", config = { show_path = "relative" } },
	["d"] = "delete",
	["r"] = "rename",
	["c"] = { "copy", config = { show_path = "relative" } },
	["m"] = { "move", config = { show_path = "relative" } },
	["x"] = "cut_to_clipboard",
	["p"] = "paste_from_clipboard",

	-- ── Trash (safer delete) ─────────────────────────
	["T"] = trash_delete,

	-- ── Copy path variants ───────────────────────────
	["Y"] = function(state)
		copy_path(state, "absolute")
	end,
	["y"] = function(state)
		copy_path(state, "relative")
	end,
	["yn"] = function(state)
		copy_path(state, "filename")
	end,
	["ys"] = function(state)
		copy_path(state, "stem")
	end,
	["yd"] = function(state)
		copy_path(state, "directory")
	end,
	["yc"] = copy_file_content,

	-- ── System integration ───────────────────────────
	["O"] = system_open,
	["D"] = diff_file,

	-- ── File info & permissions ──────────────────────
	["I"] = file_info_popup,
	["X"] = toggle_executable,

	-- ── Terminal ──────────────────────────────────────
	["<C-t>"] = open_terminal_here,

	-- ── Snacks picker integration ────────────────────
	["gf"] = picker_find_in_dir,
	["gg"] = picker_grep_in_dir,

	-- ── Git log ──────────────────────────────────────
	["gl"] = git_log_file,

	-- ── Source navigation ────────────────────────────
	["[d"] = "prev_source",
	["]d"] = "next_source",

	-- ── Sort operations ──────────────────────────────
	["oc"] = { "order_by_created", nowait = true },
	["od"] = { "order_by_diagnostics", nowait = true },
	["og"] = { "order_by_git_status", nowait = true },
	["om"] = { "order_by_modified", nowait = true },
	["on"] = { "order_by_name", nowait = true },
	["os"] = { "order_by_size", nowait = true },
	["ot"] = { "order_by_type", nowait = true },

	-- ── Expand / collapse ────────────────────────────
	["z"] = "close_all_nodes",
	["Z"] = "expand_all_nodes",

	-- ── Information ──────────────────────────────────
	["i"] = "show_file_details",
	["?"] = "show_help",

	-- ── Refresh ──────────────────────────────────────
	["R"] = "refresh",
}
