---@file lua/core/cmdline.lua
---@description Centered floating command-line popup with search/command icons.
---@module "core.cmdline"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2027-01-01
---
---@see core.options Native options applied before this module
---@see core.icons Icon provider for command and search titles
---@see core.bootstrap Boot pipeline that calls setup()
---
-- The native command line remains the source of truth: history, completion,
-- ranges and : commands are untouched. This module mirrors getcmdline() in a
-- centered floating window while the bottom command line is temporarily
-- hidden. Keeping it as a viewer avoids reimplementing command parsing and
-- works in every UI (terminal, GUI, Neovide).
local M = {}

local state = {
	augroup = nil,
	win = nil,
	buf = nil,
	prev_cmdheight = nil,
}

---@return table icons Icon provider or an empty fallback
local function icons()
	local ok, mod = pcall(require, "core.icons")
	if ok and type(mod) == "table" then return mod end
	return {}
end

---@param category table|nil Icon category
---@param name string Icon key
---@param fallback string Fallback glyph
---@return string glyph
local function glyph(category, name, fallback)
	if type(category) == "table" and type(category[name]) == "string" then return category[name] end
	return fallback
end

---@return string title Floating window title for the current command type
local function current_title()
	local icons_ok = icons()
	local ui = icons_ok.ui or {}
	local app = icons_ok.app or {}
	local cmdtype = vim.fn.getcmdtype()

	if cmdtype == "/" then
		return " " .. glyph(ui, "Search", "") .. " " .. glyph(ui, "BoldArrowDown", "↓") .. " Search "
	elseif cmdtype == "?" then
		return " " .. glyph(ui, "Search", "") .. " " .. glyph(ui, "BoldArrowUp", "↑") .. " Search "
	elseif cmdtype == ":" then
		return " " .. glyph(ui, "ChevronRight", "❯") .. " Command "
	elseif cmdtype == "=" then
		return " " .. glyph(app, "Lua", "") .. " Lua "
	elseif cmdtype == "@" then
		return " " .. glyph(ui, "Terminal", "󰞷") .. " Register "
	elseif cmdtype == ">" then
		return " " .. glyph(ui, "Terminal", "󰞷") .. " Shell "
	end
	return " " .. glyph(ui, "Pencil", "󰏫") .. " Input "
end

---@return string line Text shown inside the popup
local function current_line()
	local cmdtype = vim.fn.getcmdtype()
	local text = vim.fn.getcmdline()
	if cmdtype == ":" then return ":" .. text end
	if cmdtype == "/" or cmdtype == "?" or cmdtype == "=" or cmdtype == "@" or cmdtype == ">" then
		return cmdtype .. text
	end
	return text
end

---@return nil
local function update_popup()
	if not state.buf or not vim.api.nvim_buf_is_valid(state.buf) then return end
	vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, { current_line() })
	if state.win and vim.api.nvim_win_is_valid(state.win) then
		vim.api.nvim_win_set_config(state.win, { title = current_title() })
	end
end

---@return nil
local function close_popup()
	if state.win and vim.api.nvim_win_is_valid(state.win) then pcall(vim.api.nvim_win_close, state.win, true) end
	if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
		pcall(vim.api.nvim_buf_delete, state.buf, { force = true })
	end
	state.win, state.buf = nil, nil
	if state.prev_cmdheight ~= nil then
		vim.o.cmdheight = state.prev_cmdheight
		state.prev_cmdheight = nil
	end
end

---@return nil
local function open_popup()
	if state.win and vim.api.nvim_win_is_valid(state.win) then
		update_popup()
		return
	end

	local columns = vim.o.columns
	local lines = vim.o.lines
	local width = math.max(40, math.min(100, math.floor(columns * 0.7)))
	local row = math.max(0, math.floor((lines - 1) / 2) - 1)
	local col = math.max(0, math.floor((columns - width) / 2))

	state.buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_buf_set_option(state.buf, "buftype", "nofile")
	vim.api.nvim_buf_set_option(state.buf, "bufhidden", "wipe")
	vim.api.nvim_buf_set_option(state.buf, "swapfile", false)
	vim.api.nvim_buf_set_option(state.buf, "modifiable", true)
	vim.api.nvim_buf_set_option(state.buf, "filetype", "NvimCmdline")

	state.win = vim.api.nvim_open_win(state.buf, false, {
		relative = "editor",
		width = width,
		height = 1,
		row = row,
		col = col,
		style = "minimal",
		border = "rounded",
		title = current_title(),
		title_pos = "center",
		focusable = false,
		noautocmd = true,
		zindex = 200,
	})
	vim.wo[state.win].wrap = false
	vim.wo[state.win].winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder,FloatTitle:FloatTitle"

	if state.prev_cmdheight == nil then state.prev_cmdheight = vim.o.cmdheight end
	vim.o.cmdheight = 0
	update_popup()
end

--- Install the command-line popup autocmds (idempotent).
---@return nil
function M.setup()
	if state.augroup then return end
	state.augroup = vim.api.nvim_create_augroup("NvimEnterpriseCmdline", { clear = true })

	vim.api.nvim_create_autocmd("CmdlineEnter", {
		group = state.augroup,
		desc = "NvimEnterprise: open floating command-line popup",
		callback = function()
			open_popup()
			vim.schedule(function()
				-- Neovim may restore cmdheight after CmdlineEnter returns; hide
				-- the native bottom line once the command-line event is active.
				if state.win and vim.api.nvim_win_is_valid(state.win) then vim.o.cmdheight = 0 end
				update_popup()
			end)
		end,
	})
	vim.api.nvim_create_autocmd("CmdlineChanged", {
		group = state.augroup,
		desc = "NvimEnterprise: mirror command-line input",
		callback = update_popup,
	})
	vim.api.nvim_create_autocmd("CmdlineLeave", {
		group = state.augroup,
		desc = "NvimEnterprise: close floating command-line popup",
		callback = close_popup,
	})
end

return M
