---@file lua/config/extras_browser.lua
---@description ExtrasBrowser — interactive LazyVim extras browser, toggler and persistence manager (singleton)
---@module "config.extras_browser"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.class Base OOP system (ExtrasBrowser extends Class)
---@see core.utils File I/O, deep copy, table contains utilities
---@see core.platform Platform singleton (path resolution, config_dir, has_nerd_font)
---@see core.icons Centralized icon definitions (UI, git, misc)
---@see core.logger Structured logging (Logger:for_module)
---@see core.settings Settings singleton (extras enabled state, float_border)
---@see config.commands Registers :NvimExtras command that calls ExtrasBrowser:show()
---@see plugins.lazyvim_extras.extras_loader Consumes the extras list written by ExtrasBrowser
---
---@see https://github.com/LazyVim/LazyVim LazyVim extras specification format
---
local Class = require("core.class")
local utils = require("core.utils")
local platform = require("core.platform")
local icons = require("core.icons")
local Logger = require("core.logger")

local log = Logger:for_module("config.extras_browser")

-- HIGHLIGHT NAMESPACE
--
-- Dedicated namespace for all highlights in the extras browser
-- floating window. Using a named namespace instead of -1 avoids
-- the deprecated nvim_buf_clear_namespace(buf, -1, ...) signature
-- and enables targeted highlight management without affecting
-- other plugins or extmarks.

---@type integer
local ns = vim.api.nvim_create_namespace("nvimenterprise_extras_browser")

-- CLASS DEFINITION

---@class ExtrasBrowser : Class
---@field _settings Settings Reference to the Settings singleton for reading/writing extras state
local ExtrasBrowser = Class:extend("ExtrasBrowser")

-- STATIC DATA
--
-- The load-priority map and the full LazyVim extras catalog live in
-- config.extras_browser.data so this module stays focused on browser
-- behaviour (toggle, persistence, UI).

local data = require("config.extras_browser.data")
ExtrasBrowser.PRIORITY = data.priority
ExtrasBrowser.DEFAULT_PRIORITY = data.default_priority
ExtrasBrowser.CATALOG = data.catalog

-- CONSTRUCTOR

--- Initialize a new ExtrasBrowser instance.
---
--- Acquires a reference to the Settings singleton for reading the
--- current extras state and writing toggled changes.
function ExtrasBrowser:init()
	self._settings = require("core.settings")
end

-- INTERNAL — PRIORITY & SORTING
--
-- Extras must be loaded in a specific order to satisfy implicit
-- dependencies (e.g., dap.core before dap.nlua, completion engines
-- before coding extras). The priority system enforces this by
-- sorting the extras list before writing to settings.lua.

--- Get the load priority of an extra.
---
--- Looks up the extra ID in the PRIORITY table. Returns
--- DEFAULT_PRIORITY (500) for unlisted extras, placing them
--- in the "languages" tier.
---
---@param extra_id string Fully qualified extra ID (e.g. `"lazyvim.plugins.extras.coding.blink"`)
---@return number priority Load priority (lower = loaded first)
---@private
function ExtrasBrowser:_get_priority(extra_id)
	return self.PRIORITY[extra_id] or self.DEFAULT_PRIORITY
end

--- Sort an extras list by load priority.
---
--- Creates a sorted copy (does not mutate the input). Extras with
--- lower priority numbers come first. Within the same priority
--- tier, extras are sorted alphabetically for determinism.
---
---@param extras string[] List of extra IDs to sort
---@return string[] sorted New list sorted by priority then alphabetically
---@private
function ExtrasBrowser:_sort_by_priority(extras)
	local sorted = vim.deepcopy(extras)
	table.sort(sorted, function(a, b)
		local pa = self:_get_priority(a)
		local pb = self:_get_priority(b)
		if pa ~= pb then return pa < pb end
		return a < b
	end)
	return sorted
end

-- INTERNAL — SETTINGS READ
--
-- The extras list in settings.lua can appear in two formats:
--
-- Format 1 (canonical):
--   lazyvim_extras = { enabled = true, extras = { "...", "..." } }
--
-- Format 2 (legacy / flat array):
--   lazyvim_extras = { enabled = true, "...", "..." }
--
-- Both _enabled_map() and _get_current_extras() handle both formats
-- transparently. On write, we always normalize to Format 1.

--- Build a hash set of currently enabled extra IDs for O(1) lookup.
---
--- Reads from the Settings singleton and handles both the canonical
--- `{ extras = {...} }` format and the legacy flat array format.
---
---@return table<string, boolean> map Extra ID → `true` for each enabled extra
---@private
function ExtrasBrowser:_enabled_map()
	local lazyvim_extras = self._settings:get("lazyvim_extras", {})
	local map = {}

	-- Format 1: extras in a sub-table "extras"
	if lazyvim_extras.extras and type(lazyvim_extras.extras) == "table" then
		for _, id in ipairs(lazyvim_extras.extras) do
			map[id] = true
		end
	end

	-- Format 2: extras as direct array entries in lazyvim_extras
	for _, id in ipairs(lazyvim_extras) do
		if type(id) == "string" then map[id] = true end
	end

	return map
end

--- Get the current extras list as an ordered, deduplicated array.
---
--- Collects extras from both the canonical and legacy formats,
--- deduplicates via a `seen` set, and preserves insertion order.
---
---@return string[] current Ordered list of currently enabled extra IDs
---@private
function ExtrasBrowser:_get_current_extras()
	local lazyvim_extras = self._settings:get("lazyvim_extras", {})
	local current = {}
	local seen = {}

	-- Collect from sub-table "extras" if it exists
	if lazyvim_extras.extras and type(lazyvim_extras.extras) == "table" then
		for _, id in ipairs(lazyvim_extras.extras) do
			if type(id) == "string" and not seen[id] then
				table.insert(current, id)
				seen[id] = true
			end
		end
	end

	-- Collect from direct array entries
	for _, id in ipairs(lazyvim_extras) do
		if type(id) == "string" and not seen[id] then
			table.insert(current, id)
			seen[id] = true
		end
	end

	return current
end

--- Build the flat display list for the browser UI.
---
--- Iterates over all CATALOG categories and extras, enriches each
--- entry with its current enabled/disabled state, and sorts the
--- result: enabled extras first, then by category, then by name.
---
---@return table[] list Array of `{ id, name, desc, category, enabled }` entries
---@private
function ExtrasBrowser:_build_list()
	local enabled = self:_enabled_map()
	local list = {}

	for category, extras in pairs(self.CATALOG) do
		for _, extra in ipairs(extras) do
			table.insert(list, {
				id = extra.id,
				name = extra.name,
				desc = extra.desc,
				category = category,
				enabled = enabled[extra.id] == true,
			})
		end
	end

	-- Sort: enabled first, then alphabetically by category + name
	table.sort(list, function(a, b)
		if a.enabled ~= b.enabled then return a.enabled end
		if a.category ~= b.category then return a.category < b.category end
		return a.name < b.name
	end)

	return list
end

-- TOGGLE
--
-- The toggle operation is the core mutation: it adds or removes an
-- extra from the enabled list, re-sorts by priority, updates
-- in-memory settings, and persists to disk.

--- Toggle an extra on or off.
---
--- If the extra is currently enabled, removes it from the list.
--- If disabled, adds it. After mutation, the list is re-sorted
--- by priority, the in-memory settings are updated to canonical
--- format, and the change is persisted to disk.
---
--- ```lua
--- local extras_browser = require("config.extras_browser")
--- local now_enabled = extras_browser:toggle("lazyvim.plugins.extras.lang.python")
--- -- now_enabled == true  (was disabled, now enabled)
--- ```
---
---@param extra_id string Fully qualified extra ID to toggle
---@return boolean new_state `true` if the extra is now enabled, `false` if disabled
function ExtrasBrowser:toggle(extra_id)
	local current = self:_get_current_extras()
	local found = false

	for i, id in ipairs(current) do
		if id == extra_id then
			table.remove(current, i)
			found = true
			break
		end
	end

	if not found then table.insert(current, extra_id) end

	-- Sort by priority before saving
	current = self:_sort_by_priority(current)

	-- Update in memory (normalize to the canonical format)
	local merged = self._settings:all()
	merged.lazyvim_extras = {
		enabled = #current > 0,
		extras = current,
	}

	-- Write to disk
	self:_save_extras(current)

	return not found
end

-- INTERNAL — PERSISTENCE
--
-- Writes the extras list to root settings.lua by replacing the
-- ENTIRE lazyvim_extras = { ... } block. Uses brace-depth tracking
-- to find the correct closing brace (handles nested tables).
--
-- Strategy:
-- 1. Read settings.lua as raw text
-- 2. Find lazyvim_extras = { via pattern match
-- 3. Track brace depth to find the matching closing }
-- 4. Replace the entire block with a freshly built one
-- 5. Preserve all surrounding content (comments, formatting)

--- Save the extras list to the root `settings.lua` file on disk.
---
--- Rebuilds the entire `lazyvim_extras = { ... }` block with
--- priority-sorted extras and replaces it in the file via
--- `_replace_lazyvim_extras_block()`.
---
---@param extras string[] Priority-sorted list of extra IDs to write
---@private
function ExtrasBrowser:_save_extras(extras)
	local path = platform:path_join(platform.config_dir, "settings.lua")
	local content, err = utils.read_file(path)
	if not content then
		log:error("Cannot read settings.lua: %s", err or "unknown")
		return
	end

	-- Ensure extras are sorted by priority
	extras = self:_sort_by_priority(extras)

	-- Build the new lazyvim_extras block
	local new_block
	if #extras > 0 then
		local extras_lines = {}
		for _, id in ipairs(extras) do
			table.insert(extras_lines, string.format('\t\t\t"%s",', id))
		end
		new_block = string.format(
			"lazyvim_extras = {\n\t\tenabled = true,\n\t\textras = {\n%s\n\t\t},\n\t}",
			table.concat(extras_lines, "\n")
		)
	else
		new_block = "lazyvim_extras = {\n\t\tenabled = true,\n\t}"
	end

	-- Replace the entire lazyvim_extras = { ... } block
	local new_content = self:_replace_lazyvim_extras_block(content, new_block)

	if not new_content then
		log:error("Could not find lazyvim_extras block in settings.lua")
		vim.notify("Could not find lazyvim_extras block in settings.lua", vim.log.levels.ERROR, { title = "NvimExtras" })
		return
	end

	local ok, write_err = utils.write_file(path, new_content)
	if not ok then
		log:error("Cannot write settings.lua: %s", write_err or "unknown")
	else
		log:info("Updated lazyvim_extras in settings.lua (%d extras, priority-sorted)", #extras)
	end
end

--- Replace the `lazyvim_extras = { ... }` block in file content.
---
--- Finds the block start via pattern match, then uses brace-depth
--- tracking to locate the matching closing brace (correctly handles
--- nested `{ ... }` tables within the block). Also consumes a
--- trailing comma after the closing brace if present.
---
---@param content string The full settings.lua file content
---@param new_block string The replacement block (without trailing comma)
---@return string|nil new_content The modified content, or `nil` if the block was not found
---@private
function ExtrasBrowser:_replace_lazyvim_extras_block(content, new_block)
	local start_pos = content:find("lazyvim_extras%s*=%s*%{")
	if not start_pos then return nil end

	local brace_start = content:find("%{", start_pos)
	if not brace_start then return nil end

	local depth = 0
	local end_pos = nil

	for i = brace_start, #content do
		local ch = content:sub(i, i)
		if ch == "{" then
			depth = depth + 1
		elseif ch == "}" then
			depth = depth - 1
			if depth == 0 then
				end_pos = i
				break
			end
		end
	end

	if not end_pos then return nil end

	-- Check if there's a trailing comma after the closing brace
	local after_brace = content:sub(end_pos + 1, end_pos + 1)
	if after_brace == "," then end_pos = end_pos + 1 end

	local replacement = new_block .. ","
	local before = content:sub(1, start_pos - 1)
	local after = content:sub(end_pos + 1)

	return before .. replacement .. after
end

-- UI — FLOATING WINDOW BROWSER
--
-- Opens a centered floating window with all available extras,
-- grouped by category. The user can toggle extras with <CR> or
-- <Space> and close with q or <Esc>. Changes are persisted
-- immediately and take effect after a Neovim restart.
--
-- All highlights use the dedicated `ns` namespace created at
-- module level. This avoids the deprecated nvim_buf_add_highlight
-- / nvim_buf_clear_namespace calls with ns_id = -1, and isolates
-- our highlights from other plugins.

--- Show the extras browser in a centered floating window.
---
--- Builds a scratch buffer with:
--- - Title header with Lazy icon
--- - Help line (toggle/close keymaps)
--- - Category headers (── Category ──────)
--- - Extra lines: [ON]/[OFF] marker + name + description
--- - Footer with restart reminder and sort info
---
--- Keymaps (buffer-local):
--- - `<CR>` / `<Space>` — Toggle the extra under the cursor
--- - `q` / `<Esc>` — Close the browser window
---
--- Visual feedback:
--- - `DiagnosticOk` highlight for enabled extras
--- - `Comment` highlight for disabled extras
--- - `Title` for category headers
--- - `Special` for the title
--- - `DiagnosticInfo` for the help line
--- - `DiagnosticWarn` for the footer
--- - `vim.notify` confirmation on each toggle
function ExtrasBrowser:show()
	local list = self:_build_list()
	local buf = vim.api.nvim_create_buf(false, true)

	-- ── Build display lines ──────────────────────────────────────
	local lines = {
		" " .. icons.misc.Lazy .. " LazyVim Extras Browser",
		"",
		" Toggle: <CR> or <Space>  │  Close: q / <Esc>  │  Restart needed after changes",
		"",
	}

	local current_category = ""
	---@type table<integer, table>
	local line_to_extra = {}

	for _, extra in ipairs(list) do
		if extra.category ~= current_category then
			current_category = extra.category
			table.insert(lines, " ── " .. current_category .. " " .. string.rep("─", 50 - #current_category))
			table.insert(lines, "")
		end

		local marker = (extra.enabled and (platform.has_nerd_font and icons.ui.Check or "[X]")) or "   "
		local status = extra.enabled and " [ON] " or " [OFF]"
		local line = string.format(" %s%s %-22s %s", marker, status, extra.name, extra.desc)
		table.insert(lines, line)
		line_to_extra[#lines] = extra
	end

	table.insert(lines, "")
	table.insert(lines, " " .. icons.ui.Fire .. " Restart Neovim after changes to apply extras")
	table.insert(lines, " " .. icons.ui.Gear .. " Extras are auto-sorted by load priority")

	-- ── Buffer setup ─────────────────────────────────────────────
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	vim.bo[buf].modifiable = false
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].filetype = "nvimextras"

	-- ── Window geometry ──────────────────────────────────────────
	local width = 80
	local height = math.min(#lines, math.floor(vim.o.lines * 0.8))
	local ui_info = vim.api.nvim_list_uis()[1]
	local row = math.floor((ui_info.height - height) / 2)
	local col = math.floor((ui_info.width - width) / 2)

	local win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		row = row,
		col = col,
		width = width,
		height = height,
		style = "minimal",
		border = self._settings:get("ui.float_border", "rounded"),
		title = " " .. icons.misc.Lazy .. " Extras ",
		title_pos = "center",
	})

	vim.wo[win].cursorline = true
	vim.wo[win].winblend = 0

	-- ── Highlights (using dedicated namespace + extmarks) ────────
	for i, line in ipairs(lines) do
		local hl_group
		if line:match("^%s*──") then
			hl_group = "Title"
		elseif line:match("LazyVim Extras") then
			hl_group = "Special"
		elseif line:match("%[ON%]") then
			hl_group = "DiagnosticOk"
		elseif line:match("%[OFF%]") then
			hl_group = "Comment"
		elseif line:match("Toggle:") then
			hl_group = "DiagnosticInfo"
		elseif line:match("Restart") or line:match("auto%-sorted") then
			hl_group = "DiagnosticWarn"
		end

		if hl_group then
			vim.api.nvim_buf_set_extmark(buf, ns, i - 1, 0, {
				end_row = i - 1,
				end_col = #line,
				hl_group = hl_group,
			})
		end
	end

	-- ── Keymaps (buffer-local) ───────────────────────────────────
	local self_ref = self
	local close = function()
		if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
	end

	local toggle = function()
		local cursor_line = vim.api.nvim_win_get_cursor(win)[1]
		local extra = line_to_extra[cursor_line]
		if not extra then return end

		local new_state = self_ref:toggle(extra.id)
		extra.enabled = new_state

		-- Update the single toggled line (no full redraw)
		local marker = new_state and icons.ui.Check or "  "
		local status = new_state and " [ON] " or " [OFF]"
		local new_line = string.format(" %s%s %-22s %s", marker, status, extra.name, extra.desc)

		vim.bo[buf].modifiable = true
		vim.api.nvim_buf_set_lines(buf, cursor_line - 1, cursor_line, false, { new_line })
		vim.bo[buf].modifiable = false

		-- Update highlight for the toggled line (clear + re-apply via extmarks)
		vim.api.nvim_buf_clear_namespace(buf, ns, cursor_line - 1, cursor_line)
		vim.api.nvim_buf_set_extmark(buf, ns, cursor_line - 1, 0, {
			end_row = cursor_line - 1,
			end_col = #new_line,
			hl_group = new_state and "DiagnosticOk" or "Comment",
		})

		vim.notify(
			string.format(
				"%s %s: %s\n\nRestart Neovim to apply.",
				new_state and icons.ui.Check or icons.ui.BoldClose,
				extra.name,
				new_state and "enabled" or "disabled"
			),
			vim.log.levels.INFO,
			{ title = "LazyVim Extras" }
		)
	end

	vim.keymap.set("n", "q", close, { buffer = buf, silent = true })
	vim.keymap.set("n", "<Esc>", close, { buffer = buf, silent = true })
	vim.keymap.set("n", "<CR>", toggle, { buffer = buf, silent = true })
	vim.keymap.set("n", "<Space>", toggle, { buffer = buf, silent = true })
end

-- SINGLETON
--
-- ExtrasBrowser is instantiated once and returned directly by require().
-- The Settings reference is acquired in :init() on first construction.

---@type ExtrasBrowser|nil
---@private
local _instance = nil

--- Get or create the ExtrasBrowser singleton instance.
---
--- On first call, creates a new `ExtrasBrowser` instance which
--- acquires a reference to the Settings singleton in `:init()`.
--- On subsequent calls, returns the cached instance.
---
---@return ExtrasBrowser instance The global ExtrasBrowser singleton
---@private
local function get_instance()
	if not _instance then
		_instance = ExtrasBrowser:new() --[[@as ExtrasBrowser]]
	end
	return _instance
end

return get_instance()
