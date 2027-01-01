---@file lua/plugins/ui/snacks.lua
---@description Snacks — Swiss-army knife plugin (git, buffers, rename, UI toggles)
---@module "plugins.ui.snacks"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings              Plugin enable/disable guard, animation preferences
---@see core.icons                 Icon provider (keymaps, toggles)
---@see plugins.code.lsp                Keymap conflict: gd/gD/gr/gi/gy handled by LSP config
---@see plugins.editor.diffview    Keymap conflict: <leader>gd handled by DiffView
---@see plugins.editor.gitsigns    Git signs integration (toggles, blame)
---@see plugins.code.treesitter         Treesitter scope detection for indent/scope modules
---
-- GUARD

local settings_ok, settings = pcall(require, "core.settings")
if settings_ok and not settings:is_plugin_enabled("snacks") then return {} end

-- SAFE REQUIRES
--
-- Icons are loaded defensively: if core.icons is unavailable (e.g.
-- during minimal startup or testing), a hardcoded fallback table
-- with all required icon categories is used. This guarantees snacks
-- keymaps and notifications never crash on missing icons.

local icons_ok, icons = pcall(require, "core.icons")

if not icons_ok or not icons then
	icons = {
		diagnostics = { Error = " ", Warn = " ", Info = " ", Hint = "󰌵 " },
		ui = {
			Bug = " ",
			Pencil = "●",
			Search = " ",
			File = "󰈔",
			Folder = "󰉋",
			Gear = "󰒓",
			Terminal = "󰞷",
			Code = "󰅩",
			History = "󰄉",
			BookMark = "󰃀",
			List = "󰗚",
			Star = "󰓎",
			Keyboard = "",
			Close = "×",
			Rocket = "󰓅",
			Target = "󰓾",
			Telescope = "󰭎",
			Dashboard = "󰕮",
			Project = "󰉏",
		},
		git = { Branch = "", Git = "󰊢", Diff = "" },
		misc = { Lazy = "󰒲", Neovim = "" },
	}
end

--- Safely access an icon from a table with fallback.
---@param tbl table|nil Icon category table (e.g. `icons.ui`)
---@param key string Icon key name (e.g. `"Search"`)
---@param fallback string Fallback string if key is missing
---@return string icon The resolved icon or fallback
local function icon(tbl, key, fallback)
	if type(tbl) == "table" and tbl[key] ~= nil then return tbl[key] end
	return fallback or ""
end

--- Cached icon category references for repeated use.
---@type table<string, string>
local ui = icons.ui or {}
---@type table<string, string>
local gi = icons.git or {}
---@type table<string, string>
local dg = icons.diagnostics or {}

-- SAFE SETTINGS

--- Safely read a setting value with fallback.
---
--- Wraps settings:get() in pcall to handle cases where
--- core.settings failed to load or the key doesn't exist.
---@param key string Settings key path (e.g. `"ui.animations"`)
---@param default any Fallback value if setting is unavailable
---@return any value The setting value or default
---@private
local function setting(key, default)
	if not settings_ok or not settings then return default end
	local ok, val = pcall(settings.get, settings, key, default)
	return ok and val or default
end

-- SAFE SNACKS CALLER
--
-- Factory functions that produce safe callbacks for keymaps.
-- Each callback checks that the Snacks global exists and the
-- requested module/method is available before calling it.
-- This prevents errors when keymaps are triggered before
-- snacks.nvim has fully initialized.

--- Create a safe callback that calls Snacks[module][method](...).
---
--- The returned function checks that the `Snacks` global exists and
--- the requested module is available before invoking the method.
--- Shows a warning notification if Snacks is not loaded.
---@param module string Snacks module name (e.g. `"gitbrowse"`, `"lazygit"`)
---@param method string Method name (e.g. `"log"`) or `""` for direct call
---@param ... any Arguments forwarded to the method
---@return function callback Safe keymap callback
---@private
local function snacks_call(module, method, ...)
	local args = { ... }
	return function()
		local ok = pcall(function()
			return Snacks
		end)
		if not ok or not Snacks then
			vim.notify("Snacks not loaded yet", vim.log.levels.WARN)
			return
		end
		local mod = Snacks[module]
		if not mod then
			vim.notify("Snacks." .. module .. " not available", vim.log.levels.WARN)
			return
		end
		if method and method ~= "" then
			if type(mod[method]) == "function" then mod[method](unpack(args)) end
		else
			if type(mod) == "function" then mod(unpack(args)) end
		end
	end
end

-- TERMINAL HELPERS
--
-- Snacks.terminal replaces ToggleTerm. These helpers preserve the
-- float/horizontal/vertical layouts, numbered terminals and the
-- send-line/send-selection workflow while adding Snacks' smart
-- terminal detection, auto-close and window stacking.

---@type string Terminal icon for keymaps and terminal titles
local term_icon = icon(ui, "Terminal", "󰞷")

--- Toggle a Snacks terminal in the requested layout.
---@param layout "float"|"horizontal"|"vertical"
---@return nil
local function terminal_toggle(layout)
	if not Snacks or not Snacks.terminal then return end
	local opts = {}
	if layout == "horizontal" then
		opts.win = { position = "bottom", height = 0.3 }
	elseif layout == "vertical" then
		opts.win = { position = "right", width = 0.4 }
	else
		opts.win = { position = "float" }
	end
	Snacks.terminal.toggle(nil, opts)
end

--- Send text to the first Snacks terminal, creating it when needed.
---@param text string Text to send (newline appended automatically)
---@return nil
local function terminal_send(text)
	if not Snacks or not Snacks.terminal then return end
	if text == "" then return end
	local prev_win = vim.api.nvim_get_current_win()
	local term = Snacks.terminal.get(nil, { count = 1 })
	if not term or not term.buf then return end
	local job_id = vim.b[term.buf].terminal_job_id
	if job_id then
		vim.fn.chansend(job_id, text .. "\n")
	else
		vim.api.nvim_chan_send(term.buf, text .. "\n")
	end
	vim.schedule(function()
		if vim.api.nvim_win_is_valid(prev_win) then vim.api.nvim_set_current_win(prev_win) end
	end)
end

-- PLUGIN SPEC
--
-- Priority 1000 + lazy = false: snacks.nvim loads at startup because
-- it provides core infrastructure (statuscolumn, bigfile, quickfile,
-- input, indent, scroll) that must be available before other plugins.

return {
	"folke/snacks.nvim",
	priority = 1000,
	lazy = false,

	-- KEYMAPS
	--
	-- Snacks is the single picker, terminal and notifier. Snacks also keeps
	-- its other modules (git, buffers, rename, zen, profiler).
	--
	-- ⚠ CONFLICT AVOIDANCE RULES:
	-- • gd/gD/gr/gi/gy → handled by LSP config, NOT here
	-- • <leader>bd     → <leader>bx (bd = BufferLinePickClose)
	-- • <leader>gd     → NOT here (gd = DiffView)

	keys = {

		-- ── Git ───────────────────────────────────────────────────────
		-- NOTE: <leader>gd NOT mapped here — handled by DiffView plugin
		{
			"<leader>ge",
			snacks_call("gitbrowse", ""),
			mode = { "n", "v" },
			desc = icon(gi, "Git", "󰊢") .. " Git browse (Snacks)",
		},
		{
			"<leader>gl",
			function()
				local ok = pcall(function()
					return Snacks
				end)
				if ok and Snacks and Snacks.git then Snacks.git.blame_line() end
			end,
			desc = icon(gi, "Branch", "") .. " Blame line",
		},

		-- ── Buffer delete ─────────────────────────────────────────────
		-- <leader>bx avoids conflict with <leader>bd (BufferLinePickClose)
		{
			"<leader>bx",
			function()
				local ok = pcall(function()
					return Snacks
				end)
				if ok and Snacks and Snacks.bufdelete then Snacks.bufdelete() end
			end,
			desc = icon(ui, "Close", "×") .. " Delete buffer (snacks)",
		},
		{
			"<leader>bD",
			function()
				local ok = pcall(function()
					return Snacks
				end)
				if ok and Snacks and Snacks.bufdelete then Snacks.bufdelete.other() end
			end,
			desc = icon(ui, "Close", "×") .. " Delete other buffers",
		},

		-- ── Rename ────────────────────────────────────────────────────
		{
			"<leader>cr",
			function()
				local ok = pcall(function()
					return Snacks
				end)
				if ok and Snacks and Snacks.rename then Snacks.rename.rename_file() end
			end,
			desc = icon(ui, "Pencil", "●") .. " Rename file",
		},

		-- ── Zen mode ──────────────────────────────────────────────────
		{
			"<leader>z",
			function()
				local ok = pcall(function()
					return Snacks
				end)
				if ok and Snacks and Snacks.zen then Snacks.zen() end
			end,
			desc = "Zen mode",
		},

		-- ── Profiler ──────────────────────────────────────────────────
		{
			"<leader>dps",
			function()
				local ok = pcall(function()
					return Snacks
				end)
				if ok and Snacks and Snacks.profiler then Snacks.profiler.scratch() end
			end,
			desc = icon(ui, "Rocket", "󰓅") .. " Profiler scratch",
		},

		-- ── Terminal ──────────────────────────────────────────────────
		{
			"<leader>tf",
			function()
				terminal_toggle("float")
			end,
			desc = term_icon .. " Float terminal",
		},
		{
			"<leader>th",
			function()
				terminal_toggle("horizontal")
			end,
			desc = term_icon .. " Horizontal terminal",
		},
		{
			"<leader>tv",
			function()
				terminal_toggle("vertical")
			end,
			desc = term_icon .. " Vertical terminal",
		},
		{
			"<leader>t1",
			function()
				if Snacks and Snacks.terminal then Snacks.terminal.toggle(nil, { count = 1 }) end
			end,
			desc = term_icon .. " Terminal #1",
		},
		{
			"<leader>t2",
			function()
				if Snacks and Snacks.terminal then Snacks.terminal.toggle(nil, { count = 2 }) end
			end,
			desc = term_icon .. " Terminal #2",
		},
		{
			"<leader>t3",
			function()
				if Snacks and Snacks.terminal then Snacks.terminal.toggle(nil, { count = 3 }) end
			end,
			desc = term_icon .. " Terminal #3",
		},
		{
			"<leader>t4",
			function()
				if Snacks and Snacks.terminal then Snacks.terminal.toggle(nil, { count = 4 }) end
			end,
			desc = term_icon .. " Terminal #4",
		},
		{
			"<C-\\>",
			function()
				if Snacks and Snacks.terminal then Snacks.terminal.toggle() end
			end,
			mode = { "n", "t" },
			desc = term_icon .. " Toggle terminal",
		},
		{
			"<leader>ts",
			function()
				terminal_send(vim.fn.getline("."))
			end,
			desc = term_icon .. " Send line to terminal",
		},
		{
			"<leader>tS",
			function()
				terminal_send(table.concat(vim.fn.getline("'<", "'>"), "\n"))
			end,
			mode = "v",
			desc = term_icon .. " Send selection to terminal",
		},
	},

	-- OPTIONS
	--
	-- Module-by-module configuration. Each module can be independently
	-- enabled/disabled. Animation-dependent modules (indent, scroll)
	-- read from settings("ui.animations") at load time.

	---@type snacks.Config
	opts = function(_, opts)
		return vim.tbl_deep_extend("force", opts or {}, {
			-- ── Dashboard (disabled — using separate dashboard plugin) ─────
			dashboard = {
				enabled = false,
			},

			-- ── Bigfile (auto-disable heavy features on large files) ──────
			bigfile = {
				enabled = true,
				size = 1.5 * 1024 * 1024, -- 1.5 MB threshold
				notify = true,
			},

			-- ── Notifier (Snacks is the single notifier) ─────────────────
			notifier = {
				enabled = true,
				timeout = 10000,
				width = { min = 40, max = 80 },
				height = { min = 1, max = 10 },
				margin = { top = 0, right = 1, bottom = 0 },
				padding = true,
				sort = { "level", "added" },
				level = vim.log.levels.TRACE,
				icons = {
					error = icon(dg, "Error", " "),
					warn = icon(dg, "Warn", " "),
					info = icon(dg, "Info", " "),
					debug = icon(ui, "Bug", " "),
					trace = icon(ui, "Pencil", "●"),
				},
				style = "compact",
				top_down = true,
			},

			-- ── Picker (Snacks is the single picker) ─────────────────────
			picker = {
				enabled = true,
				sources = {
					files = {
						hidden = true,
						ignored = false,
						follow = true,
					},
					grep = {
						hidden = true,
						ignored = false,
						follow = true,
					},
				},
				formatters = {
					file = {
						filename_first = true,
					},
				},
				win = {
					input = {
						keys = {
							["<Esc>"] = { "close", mode = { "n", "i" } },
						},
					},
				},
				icons = {
					files = {
						enabled = true,
					},
				},
			},

			-- ── Quickfile (fast file open optimization) ───────────────────
			quickfile = { enabled = true },

			-- ── Statuscolumn (custom sign/fold/git column) ────────────────
			statuscolumn = {
				enabled = true,
				left = { "mark", "sign" },
				right = { "fold", "git" },
				folds = {
					open = true,
					githl = true,
				},
			},

			-- ── Words (highlight word under cursor) ───────────────────────
			words = {
				enabled = true,
				debounce = 200,
				notify_jump = true,
				notify_end = true,
			},

			-- ── Input (vim.ui.input replacement) ──────────────────────────
			input = {
				enabled = true,
				icon = icon(ui, "Pencil", "✏"),
			},

			-- ── Indent (animated indent guides) ───────────────────────────
			indent = {
				enabled = true,
				animate = {
					enabled = setting("ui.animations", true),
					style = "out",
					easing = "linear",
					duration = {
						step = 20,
						total = 200,
					},
				},
				scope = {
					enabled = true,
					underline = false,
					only_current = true,
				},
				chunk = {
					enabled = true,
					only_current = true,
					hl = "SnacksIndentChunk",
				},
			},

			-- ── Scope (treesitter scope detection) ────────────────────────
			scope = {
				enabled = true,
				treesitter = {
					enabled = true,
				},
			},

			-- ── Scroll (smooth scrolling animations) ──────────────────────
			scroll = {
				enabled = setting("ui.animations", true),
				animate = {
					duration = { step = 15, total = 150 },
					easing = "linear",
				},
			},

			-- ── Zen (distraction-free writing mode) ───────────────────────
			zen = {
				enabled = true,
				toggles = {
					dim = true,
					git_signs = false,
					mini_diff_signs = false,
					diagnostics = false,
					inlay_hints = false,
				},
				show = {
					statusline = false,
					tabline = false,
				},
			},

			-- ── Dim (dim inactive code sections) ──────────────────────────
			dim = {
				enabled = true,
				scope = {
					min_size = 5,
					max_size = 20,
					siblings = true,
				},
			},

			-- ── Rename (LSP rename with file system update) ───────────────
			rename = { enabled = true },

			-- ── Lazygit (full lazygit integration) ────────────────────────
			lazygit = {
				enabled = true,
				configure = true,
			},

			-- ── Terminal (Snacks terminal is the single terminal) ─────────
			terminal = {
				enabled = true,
				win = {
					style = "terminal",
					position = "float",
					border = "rounded",
					width = 0.85,
					height = 0.8,
					keys = {
						["<C-h>"] = {
							[[<C-\><C-n><Cmd>lua require("core.keymaps")._navigate_window("h", "-L")<CR>]],
							mode = "t",
						},
						["<C-j>"] = {
							[[<C-\><C-n><Cmd>lua require("core.keymaps")._navigate_window("j", "-D")<CR>]],
							mode = "t",
						},
						["<C-k>"] = {
							[[<C-\><C-n><Cmd>lua require("core.keymaps")._navigate_window("k", "-U")<CR>]],
							mode = "t",
						},
						["<C-l>"] = {
							[[<C-\><C-n><Cmd>lua require("core.keymaps")._navigate_window("l", "-R")<CR>]],
							mode = "t",
						},
					},
				},
			},

			-- ── Profiler (startup profiling) ──────────────────────────────
			profiler = { enabled = true },

			-- ── Styles (shared visual settings) ───────────────────────────
			styles = {
				notification = {
					border = "rounded",
					wo = { wrap = true },
				},
				terminal = {
					border = "rounded",
				},
				input = {
					border = "rounded",
					relative = "cursor",
					row = -3,
					col = 0,
				},
			},
		})
	end,

	-- INIT — Debug globals & UI toggle mappings
	--
	-- Deferred to VeryLazy autocmd to ensure Snacks is fully loaded
	-- before accessing its toggle API.
	--
	-- Toggle mappings are registered here (not in `keys`) because
	-- Snacks.toggle returns a chainable object with :map(), which
	-- doesn't fit the lazy.nvim keys spec format.
	--
	-- ⚠ RESERVED TOGGLE KEYS (not mapped here):
	-- • <leader>uC  — Toggle Cursor Line (existing config)
	-- • <leader>uI  — Inspect Tree (existing config)
	-- • <leader>ui  — Inspect Pos (existing config)
	-- • <leader>uE/ue — Edgy toggle
	-- • <leader>ua  — Toggle Animations
	-- • <leader>ub  — Toggle Dark Background
	-- • <leader>uc  — Toggle Conceal Level
	-- • <leader>uF/uf — Toggle Auto Format

	init = function()
		vim.api.nvim_create_autocmd("User", {
			pattern = "VeryLazy",
			callback = function()
				-- ── Debug helpers (global) ─────────────────────────────
				local ok = pcall(function()
					return Snacks
				end)
				if not ok or not Snacks then return end

				_G.dd = function(...)
					Snacks.debug.inspect(...)
				end
				_G.bt = function()
					Snacks.debug.backtrace()
				end
				vim.print = _G.dd

				-- ── Toggle mappings ───────────────────────────────────
				local toggle = Snacks.toggle
				if not toggle then return end

				-- ── Appearance toggles ────────────────────────────────
				toggle
					.option("spell", {
						name = icon(ui, "BookMark", "󰃀") .. " Spelling",
					})
					:map("<leader>us")

				toggle
					.option("wrap", {
						name = icon(ui, "List", "󰗚") .. " Word Wrap",
					})
					:map("<leader>uw")

				toggle
					.option("relativenumber", {
						name = "  Relative Numbers",
					})
					:map("<leader>uL")

				-- ── Neovim feature toggles ────────────────────────────
				toggle.line_number():map("<leader>ul")
				toggle.diagnostics():map("<leader>ud")
				toggle.treesitter():map("<leader>uT")
				toggle.inlay_hints():map("<leader>uh")

				-- ── Snacks feature toggles ────────────────────────────
				toggle.dim():map("<leader>uD")
				toggle.zen():map("<leader>uz")
				toggle.zoom():map("<leader>uZ")
				toggle.scroll():map("<leader>uS")
				toggle.words():map("<leader>uW")

				-- ── Profiler toggles ──────────────────────────────────
				toggle.profiler():map("<leader>dpp")
				toggle.profiler_highlights():map("<leader>dph")
			end,
		})
	end,
}
