---@file lua/core/keymaps/registrations.lua
---@description General and plugin keymap registration functions for core.keymaps.
---@module "core.keymaps.registrations"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

local icons = require("core.icons")

return function(M)
	-- GENERAL KEYMAPS
	--
	-- All non-plugin keymaps: better defaults, cursor movement, search,
	-- empty lines, undo breakpoints, indentation, yank/paste, move lines,
	-- window navigation/resize/management, buffer switching, tab mgmt,
	-- diagnostic navigation, quickfix/location list, and clipboard.
	--
	-- All registered through M.map() with source "general" for
	-- conflict detection.

	--- Register all general-purpose (non-plugin) keymaps.
	---
	--- All keymaps are registered through `M.map()` with source `"general"`
	--- to participate in conflict detection.
	---@private
	function M._register_general()
		local map = M.map

		-- ── Better defaults ──────────────────────────────────────────────
		map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" }, "general")
		map({ "i", "x", "n", "s" }, "<C-s>", "<cmd>w<cr><esc>", { desc = icons.ui.Lock .. " Save file" }, "general")
		map("n", "<leader>qq", "<cmd>qa<cr>", { desc = icons.ui.SignOut .. " Quit all" }, "general")
		map("n", "<leader>fn", "<cmd>enew<cr>", { desc = icons.ui.NewFile .. " New file" }, "general")

		-- ── Better up/down (respects wrapped lines) ──────────────────────
		map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { desc = "Down", expr = true }, "general")
		map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { desc = "Up", expr = true }, "general")
		map({ "n", "x" }, "<Down>", "v:count == 0 ? 'gj' : 'j'", { desc = "Down", expr = true }, "general")
		map({ "n", "x" }, "<Up>", "v:count == 0 ? 'gk' : 'k'", { desc = "Up", expr = true }, "general")

		-- ── Better search (center + unfold) ──────────────────────────────
		map("n", "n", "'Nn'[v:searchforward].'zv'", { desc = "Next search result", expr = true }, "general")
		map("n", "N", "'nN'[v:searchforward].'zv'", { desc = "Prev search result", expr = true }, "general")
		map({ "x", "o" }, "n", "'Nn'[v:searchforward]", { desc = "Next search result", expr = true }, "general")
		map({ "x", "o" }, "N", "'nN'[v:searchforward]", { desc = "Prev search result", expr = true }, "general")

		-- ── Add empty lines ──────────────────────────────────────────────
		map("n", "]<Space>", function()
			local count = vim.v.count1
			local lines = {} ---@type string[]
			for _ = 1, count do
				lines[#lines + 1] = ""
			end
			vim.api.nvim_put(lines, "l", true, false)
		end, { desc = "Add empty line below" }, "general")

		map("n", "[<Space>", function()
			local count = vim.v.count1
			local lines = {} ---@type string[]
			for _ = 1, count do
				lines[#lines + 1] = ""
			end
			local row = vim.api.nvim_win_get_cursor(0)[1]
			vim.api.nvim_buf_set_lines(0, row - 1, row - 1, false, lines)
		end, { desc = "Add empty line above" }, "general")

		-- ── Undo breakpoints in insert mode ──────────────────────────────
		map("i", ",", ",<C-g>u", { desc = "Undo breakpoint", silent = false }, "general")
		map("i", ".", ".<C-g>u", { desc = "Undo breakpoint", silent = false }, "general")
		map("i", ";", ";<C-g>u", { desc = "Undo breakpoint", silent = false }, "general")

		-- ── Leave insert mode ────────────────────────────────────────────
		map("i", "jj", "<Esc>", { silent = true, desc = "Leave Insert Mode" }, "general")

	-- ── Toggle line numbers ──────────────────────────────────────────
	--stylua: ignore start
	map( "n", "<leader>N", "<cmd>exec &nu==&rnu? 'se nu!' : 'se rnu!'<CR>", { noremap = true, silent = true, desc = "Toggle Line Numbers" }, "general")
		--stylua: ignore end

		-- ── Better indenting (stay in visual mode) ───────────────────────
		-- map("v", "<", "<gv", { desc = "Indent left" }, "general")
		-- map("v", ">", ">gv", { desc = "Indent right" }, "general")

		-- ── Don't yank on x/X ───────────────────────────────────────────
		map("n", "x", '"_x', { desc = "Delete char (no yank)" }, "general")
		map("n", "X", '"_X', { desc = "Delete char back (no yank)" }, "general")

		-- ── Select all ───────────────────────────────────────────────────
		map("n", "<leader>A", "gg<S-v>G", { desc = "Select all" }, "general")

		-- ── Paste without yanking in visual mode ─────────────────────────
		map("x", "p", '"_dP', { desc = "Paste (no yank)" }, "general")

		-- ── Keywordprg ───────────────────────────────────────────────────
		map("n", "<leader>K", "<cmd>norm! K<cr>", { desc = icons.ui.List .. " Keywordprg" }, "general")

		-- ── Redraw / clear ───────────────────────────────────────────────
		map(
			"n",
			"<leader>ur",
			"<cmd>nohlsearch<bar>diffupdate<bar>normal! <C-L><cr>",
			{ desc = icons.ui.Refresh .. " Redraw / Clear hlsearch" },
			"general"
		)

		-- ── Move lines ───────────────────────────────────────────────────
		map("n", "<M-j>", "<cmd>execute 'move .+' . v:count1<cr>==", { desc = "Move line down" }, "general")
		map("n", "<M-k>", "<cmd>execute 'move .-' . (v:count1 + 1)<cr>==", { desc = "Move line up" }, "general")
		map("i", "<M-j>", "<esc><cmd>m .+1<cr>==gi", { desc = "Move line down" }, "general")
		map("i", "<M-k>", "<esc><cmd>m .-2<cr>==gi", { desc = "Move line up" }, "general")
		map("v", "<M-j>", ":m '>+1<cr>gv=gv", { desc = "Move selection down" }, "general")
		map("v", "<M-k>", ":m '<-2<cr>gv=gv", { desc = "Move selection up" }, "general")

		-- ── Windows: navigation ──────────────────────────────────────────
		M._apply_window_navigation()

		-- ── Windows: resize ──────────────────────────────────────────────
		map("n", "<C-Up>", "<cmd>resize +2<cr>", { desc = "Increase height" }, "general")
		map("n", "<C-Down>", "<cmd>resize -2<cr>", { desc = "Decrease height" }, "general")
		map("n", "<C-Right>", "<cmd>vertical resize +2<cr>", { desc = "Increase width" }, "general")
		map("n", "<C-Left>", "<cmd>vertical resize -2<cr>", { desc = "Decrease width" }, "general")

		-- ── Windows: management ──────────────────────────────────────────
		map("n", "<leader>wd", "<C-w>c", { desc = icons.ui.BoldClose .. " Close window" }, "general")
		map("n", "<leader>w|", "<C-w>v", { desc = "Vertical split" }, "general")
		map("n", "<leader>w-", "<C-w>s", { desc = "Horizontal split" }, "general")
		map("n", "<leader>wo", "<C-w>o", { desc = "Close other windows" }, "general")
		map("n", "<leader>w=", "<C-w>=", { desc = "Equalize windows" }, "general")
		map("n", "<leader>wT", "<C-w>T", { desc = "Move to new tab" }, "general")

		-- ── Split shortcuts (quick access aliases) ───────────────────────
		map("n", "<leader>|", "<C-w>v", { desc = "Vertical split" }, "general")
		map("n", "<leader>-", "<C-w>s", { desc = "Horizontal split" }, "general")

		-- ── Buffers ──────────────────────────────────────────────────────
		map("n", "<leader>bb", "<cmd>e #<cr>", { desc = "Alternate buffer" }, "general")
		map("n", "<leader>bn", "<cmd>enew<cr>", { desc = icons.ui.NewFile .. " New buffer" }, "general")

		-- ── Tabs ─────────────────────────────────────────────────────────
		map("n", "<leader><Tab><Tab>", "<cmd>tabnew<cr>", { desc = "New tab" }, "general")
		map("n", "<leader><Tab>d", "<cmd>tabclose<cr>", { desc = "Close tab" }, "general")
		map("n", "<leader><Tab>o", "<cmd>tabonly<cr>", { desc = "Close other tabs" }, "general")
		map("n", "<leader><Tab>]", "<cmd>tabnext<cr>", { desc = "Next tab" }, "general")
		map("n", "<leader><Tab>[", "<cmd>tabprevious<cr>", { desc = "Prev tab" }, "general")
		map("n", "<leader><Tab>f", "<cmd>tabfirst<cr>", { desc = "First tab" }, "general")
		map("n", "<leader><Tab>l", "<cmd>tablast<cr>", { desc = "Last tab" }, "general")

		-- ── Diagnostics: quick navigation ────────────────────────────────
		local severity = vim.diagnostic.severity

		map("n", "[d", function()
			vim.diagnostic.jump({ count = -1, float = true })
		end, { desc = "Prev diagnostic" }, "general")

		map("n", "]d", function()
			vim.diagnostic.jump({ count = 1, float = true })
		end, { desc = "Next diagnostic" }, "general")

		map("n", "[e", function()
			vim.diagnostic.jump({ count = -1, severity = severity.ERROR, float = true })
		end, { desc = "Prev error" }, "general")

		map("n", "]e", function()
			vim.diagnostic.jump({ count = 1, severity = severity.ERROR, float = true })
		end, { desc = "Next error" }, "general")

		map("n", "[w", function()
			vim.diagnostic.jump({ count = -1, severity = severity.WARN, float = true })
		end, { desc = "Prev warning" }, "general")

		map("n", "]w", function()
			vim.diagnostic.jump({ count = 1, severity = severity.WARN, float = true })
		end, { desc = "Next warning" }, "general")

		-- ── Quickfix and location list ───────────────────────────────────
		map("n", "<leader>xq", "<cmd>copen<cr>", { desc = "Quickfix list" }, "general")
		map("n", "<leader>xl", "<cmd>lopen<cr>", { desc = "Location list" }, "general")
		map("n", "[q", "<cmd>cprevious<cr>", { desc = "Prev quickfix" }, "general")
		map("n", "]q", "<cmd>cnext<cr>", { desc = "Next quickfix" }, "general")
		map("n", "[Q", "<cmd>cfirst<cr>", { desc = "First quickfix" }, "general")
		map("n", "]Q", "<cmd>clast<cr>", { desc = "Last quickfix" }, "general")

		-- ── Clipboard (system register) ──────────────────────────────────
		map({ "n", "v" }, "<leader>y", '"+y', { desc = "Yank to clipboard" }, "general")
		map("n", "<leader>Y", '"+yg_', { desc = "Yank line to clipboard" }, "general")
		map({ "n", "v" }, "<leader>p", '"+p', { desc = "Paste from clipboard" }, "general")
		map({ "n", "v" }, "<leader>P", '"+P', { desc = "Paste before from clipboard" }, "general")
	end

	-- PLUGIN-SPECIFIC KEYMAPS
	--
	-- Keymaps for plugins not managed via lazy.nvim `keys = {}`.
	-- Each plugin section uses lazy require() so the plugin is only
	-- loaded when the keymap is first triggered. All keymaps registered
	-- through M.map() with explicit source names for conflict detection.

	--- Register keymaps for plugins not managed via lazy.nvim `keys = {}`.
	---@private
	function M._register_plugin_keymaps()
		local map = M.map

		-- ── Snacks picker: core shortcuts ────────────────────────────────
		map("n", "<leader>/", function()
			Snacks.picker.grep()
		end, { desc = icons.ui.Search .. " Grep (live)" }, "snacks")

		map("n", "<leader>,", function()
			Snacks.picker.buffers()
		end, { desc = icons.ui.Tab .. " Buffers" }, "snacks")

		map("n", "<leader>:", function()
			Snacks.picker.command_history()
		end, { desc = "Command history" }, "snacks")

		-- ── Snacks picker: find ──────────────────────────────────────────
		map("n", "<leader>ff", function()
			Snacks.picker.files()
		end, { desc = icons.ui.Search .. " Find files" }, "snacks")
		map("n", "<leader>fF", function()
			Snacks.picker.files({ hidden = true, ignored = true, follow = true })
		end, { desc = icons.ui.Search .. " Find files (all)" }, "snacks")
		map("n", "<leader>fg", function()
			Snacks.picker.git_files()
		end, { desc = icons.git.Logo .. " Git files" }, "snacks")
		map("n", "<leader>fb", function()
			Snacks.picker.buffers()
		end, { desc = icons.ui.Tab .. " Buffers" }, "snacks")
		map("n", "<leader>fr", function()
			Snacks.picker.recent()
		end, { desc = icons.ui.History .. " Recent files" }, "snacks")
		map("n", "<leader>fR", function()
			Snacks.picker.recent()
		end, { desc = icons.ui.History .. " Recent (oldfiles)" }, "snacks")
		map("n", "<leader>fp", function()
			Snacks.picker.projects()
		end, { desc = icons.ui.Project .. " Projects" }, "snacks")
		map("n", "<leader>fz", function()
			Snacks.picker.zoxide()
		end, { desc = icons.ui.Folder .. " Zoxide" }, "snacks")
		map("n", "<leader>fe", function()
			Snacks.picker.explorer()
		end, { desc = icons.ui.Folder .. " File browser" }, "snacks")
		map("n", "<leader>fE", function()
			Snacks.picker.explorer({ follow_file = true })
		end, { desc = icons.ui.Folder .. " File browser (cwd)" }, "snacks")

		-- ── Snacks picker: search ────────────────────────────────────────
		map("n", "<leader>sg", function()
			Snacks.picker.grep()
		end, { desc = icons.ui.Search .. " Grep (live)" }, "snacks")
		map({ "n", "v" }, "<leader>sw", function()
			Snacks.picker.grep_word()
		end, { desc = icons.ui.Search .. " Grep word" }, "snacks")
		map("n", "<leader>sb", function()
			Snacks.picker.lines()
		end, { desc = icons.ui.Search .. " Search in buffer" }, "snacks")
		map("n", "<leader>sR", function()
			Snacks.picker.resume()
		end, { desc = icons.ui.Refresh .. " Resume last search" }, "snacks")
		map("n", "<leader>sp", function()
			Snacks.picker.pickers()
		end, { desc = icons.ui.History .. " Previous pickers" }, "snacks")
		map("n", "<leader>sk", function()
			Snacks.picker.keymaps()
		end, { desc = icons.ui.Keyboard .. " Keymaps" }, "snacks")
		map("n", "<leader>sH", function()
			Snacks.picker.help()
		end, { desc = icons.ui.Note .. " Help tags" }, "snacks")
		map("n", "<leader>sM", function()
			Snacks.picker.man()
		end, { desc = icons.documents.Default .. " Man pages" }, "snacks")
		map("n", "<leader>sc", function()
			Snacks.picker.command_history()
		end, { desc = icons.ui.History .. " Command history" }, "snacks")
		map("n", "<leader>sC", function()
			Snacks.picker.commands()
		end, { desc = icons.ui.Terminal .. " Commands" }, "snacks")
		map("n", "<leader>sa", function()
			Snacks.picker.autocmds()
		end, { desc = icons.ui.Gear .. " Autocommands" }, "snacks")
		map("n", "<leader>sh", function()
			Snacks.picker.highlights()
		end, { desc = icons.ui.Couleur .. " Highlights" }, "snacks")
		map("n", "<leader>sj", function()
			Snacks.picker.jumps()
		end, { desc = icons.ui.BoldArrowRight .. " Jumplist" }, "snacks")
		map("n", "<leader>sl", function()
			Snacks.picker.loclist()
		end, { desc = icons.ui.List .. " Location list" }, "snacks")
		map("n", "<leader>sq", function()
			Snacks.picker.qflist()
		end, { desc = icons.ui.Bug .. " Quickfix list" }, "snacks")
		map("n", "<leader>s'", function()
			Snacks.picker.marks()
		end, { desc = icons.ui.BookMark .. " Marks" }, "snacks")
		map("n", '<leader>s"', function()
			Snacks.picker.registers()
		end, { desc = icons.ui.Copy .. " Registers" }, "snacks")

		-- ── Snacks picker: LSP integration ───────────────────────────────
		map("n", "<leader>ss", function()
			Snacks.picker.lsp_symbols()
		end, { desc = icons.kinds.Function .. " Document symbols" }, "snacks")
		map("n", "<leader>sS", function()
			Snacks.picker.lsp_workspace_symbols()
		end, { desc = icons.kinds.Function .. " Workspace symbols" }, "snacks")
		map("n", "<leader>sd", function()
			Snacks.picker.diagnostics_buffer()
		end, { desc = icons.diagnostics.Warn .. " Buffer diagnostics" }, "snacks")
		map("n", "<leader>sD", function()
			Snacks.picker.diagnostics()
		end, { desc = icons.diagnostics.Warn .. " Workspace diagnostics" }, "snacks")
		map("n", "<leader>sr", function()
			Snacks.picker.lsp_references()
		end, { desc = icons.kinds.Reference .. " References" }, "snacks")
		map("n", "<leader>si", function()
			Snacks.picker.lsp_implementations()
		end, { desc = icons.kinds.Interface .. " Implementations" }, "snacks")
		map("n", "<leader>sT", function()
			Snacks.picker.treesitter()
		end, { desc = icons.misc.Treesitter .. " Treesitter symbols" }, "snacks")

		-- ── Snacks picker: tools ─────────────────────────────────────────
		map("n", "<leader>sP", function()
			Snacks.picker.lazy()
		end, { desc = icons.misc.Lazy .. " Plugins" }, "snacks")
		map("n", "<leader>su", function()
			Snacks.picker.undo()
		end, { desc = icons.ui.History .. " Undo tree" }, "snacks")
		map("n", "<leader>se", function()
			Snacks.picker.icons()
		end, { desc = icons.ui.Art .. " Symbols (emoji/math/nerd)" }, "snacks")
		map("n", "<leader>uC", function()
			Snacks.picker.colorschemes()
		end, { desc = icons.ui.Art .. " Colorschemes" }, "snacks")

		-- ── Snacks picker: git ───────────────────────────────────────────
		map("n", "<leader>gc", function()
			Snacks.picker.git_log()
		end, { desc = icons.git.Commit .. " Commits" }, "snacks")
		map("n", "<leader>gC", function()
			Snacks.picker.git_log_file()
		end, { desc = icons.git.Commit .. " Commits (buffer)" }, "snacks")
		map("n", "<leader>gb", function()
			Snacks.picker.git_branches()
		end, { desc = icons.git.Branch .. " Branches" }, "snacks")
		map("n", "<leader>gt", function()
			Snacks.picker.git_stash()
		end, { desc = icons.git.Git .. " Stash" }, "snacks")
		map("n", "<leader>gs", function()
			Snacks.picker.git_status()
		end, { desc = icons.git.Git .. " Git status" }, "snacks")

		-- ── BufferLine ───────────────────────────────────────────────────
		map("n", "H", "<cmd>BufferLineCyclePrev<cr>", { desc = "Prev buffer" }, "bufferline")
		map("n", "L", "<cmd>BufferLineCycleNext<cr>", { desc = "Next buffer" }, "bufferline")
		map("n", "[b", "<cmd>BufferLineCyclePrev<cr>", { desc = "Prev buffer" }, "bufferline")
		map("n", "]b", "<cmd>BufferLineCycleNext<cr>", { desc = "Next buffer" }, "bufferline")
		map("n", "[B", "<cmd>BufferLineMovePrev<cr>", { desc = "Move buffer left" }, "bufferline")
		map("n", "]B", "<cmd>BufferLineMoveNext<cr>", { desc = "Move buffer right" }, "bufferline")
		map("n", "<leader>bo", "<cmd>BufferLineCloseOthers<cr>", { desc = "Close others" }, "bufferline")
		map("n", "<leader>bp", "<cmd>BufferLineTogglePin<cr>", { desc = "Toggle pin" }, "bufferline")
		map("n", "<leader>bP", "<cmd>BufferLineGroupClose ungrouped<cr>", { desc = "Close unpinned" }, "bufferline")
		map("n", "<leader>bl", "<cmd>BufferLineCloseLeft<cr>", { desc = "Close to left" }, "bufferline")
		map("n", "<leader>br", "<cmd>BufferLineCloseRight<cr>", { desc = "Close to right" }, "bufferline")
		map("n", "<leader>bs", "<cmd>BufferLineSortByDirectory<cr>", { desc = "Sort by directory" }, "bufferline")

		-- ── Notifications (Snacks notifier) ─────────────────────────────
		map("n", "<leader>snd", function()
			if Snacks and Snacks.notifier then Snacks.notifier.hide() end
		end, { desc = "Dismiss notifications" }, "snacks")

		map("n", "<leader>sna", function()
			if Snacks and Snacks.notifier then Snacks.notifier.show_history() end
		end, { desc = "Notification history" }, "snacks")

		-- ── Flash ────────────────────────────────────────────────────────
		map({ "n", "x", "o" }, "s", function()
			require("flash").jump()
		end, { desc = "Flash" }, "flash")

		map({ "n", "x", "o" }, "S", function()
			require("flash").treesitter()
		end, { desc = "Flash Treesitter" }, "flash")

		map("o", "r", function()
			require("flash").remote()
		end, { desc = "Remote Flash" }, "flash")

		map({ "o", "x" }, "R", function()
			require("flash").treesitter_search()
		end, { desc = "Treesitter search" }, "flash")

		map("c", "<C-s>", function()
			require("flash").toggle()
		end, { desc = "Toggle Flash search" }, "flash")

		-- ── Trouble ──────────────────────────────────────────────────────
		map("n", "<leader>xx", function()
			require("trouble").toggle("diagnostics")
		end, { desc = icons.diagnostics.Error .. " Diagnostics (Trouble)" }, "trouble")

		map("n", "<leader>xX", function()
			require("trouble").toggle({ mode = "diagnostics", filter = { buf = 0 } })
		end, { desc = "Buffer diagnostics" }, "trouble")

		map("n", "<leader>xt", function()
			require("trouble").toggle("todo")
		end, { desc = "TODO (Trouble)" }, "trouble")

		map("n", "<leader>xT", function()
			require("trouble").toggle({ mode = "todo", keywords = { "TODO", "FIX", "FIXME" } })
		end, { desc = "TODO/FIX/FIXME" }, "trouble")

		map("n", "<leader>xQ", function()
			require("trouble").toggle("quickfix")
		end, { desc = "Quickfix (Trouble)" }, "trouble")

		map("n", "<leader>xL", function()
			require("trouble").toggle("loclist")
		end, { desc = "Location list (Trouble)" }, "trouble")

		map("n", "<leader>cl", function()
			require("trouble").toggle("lsp")
		end, { desc = "LSP defs/refs (Trouble)" }, "trouble")
	end
end
