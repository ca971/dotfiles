---@file lua/plugins/ui/dashboard/builder.lua
---@description Segment-based line builder for the Nvim Enterprise dashboard.
---@module "plugins.ui.dashboard.builder"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2027-01-01
---
---@see plugins.ui.dashboard Dashboard renderer consuming this builder
local dw = vim.fn.strdisplaywidth
local rep = string.rep

local function ctr(s, w)
	local cur = dw(s)
	return cur >= w and s or (rep(" ", math.floor((w - cur) / 2)) .. s)
end

local B = {}

--- Create a new DashBuilder instance.
---
---@return DashBuilder builder Fresh builder with empty state
function B.new()
	return setmetatable({ lines = {}, hls = {}, grads = {}, keymap = {} }, { __index = B })
end

--- Append a raw line string.
---
---@param s string Line content
function B:raw(s)
	self.lines[#self.lines + 1] = s
end

--- Append an empty line.
function B:blank()
	self:raw("")
end

--- Append a line built from highlighted segments.
---
--- Each segment is a `{ text, hl_group }` pair where `hl_group`
--- can be `nil` for unhighlighted text. Supports centering and
--- left-padding via `opts`.
---
---@param segments { [1]: string, [2]: string|nil }[] List of `{ text, hl_group }` pairs
---@param opts? { center?: boolean, width?: integer, pad?: integer } Positioning options
---@return integer li 0-indexed line number of the appended line
function B:seg(segments, opts)
	opts = opts or {}
	local plain = ""
	for _, s in ipairs(segments) do
		plain = plain .. s[1]
	end

	local prefix = ""
	if opts.center then
		local W = opts.width or vim.o.columns
		prefix = rep(" ", math.max(0, math.floor((W - dw(plain)) / 2)))
	elseif opts.pad then
		prefix = rep(" ", opts.pad)
	end

	self:raw(prefix .. plain)
	local li = #self.lines - 1

	local byte_off = #prefix
	for _, s in ipairs(segments) do
		local seg_bytes = #s[1]
		if s[2] then self.hls[#self.hls + 1] = { li, s[2], byte_off, byte_off + seg_bytes } end
		byte_off = byte_off + seg_bytes
	end
	return li
end

--- Append a line to be gradient-highlighted.
---
--- Optionally centers the string first. The line index is recorded
--- in `self.grads` for processing by `grad_line()` during render.
---
---@param s string Line content
---@param opts? { center?: boolean, width?: integer } Centering options
function B:grad(s, opts)
	if opts and opts.center then s = ctr(s, opts.width or vim.o.columns) end
	self:raw(s)
	self.grads[#self.grads + 1] = #self.lines - 1
end

--- Mark the last appended line for full-line highlighting.
---
--- Adds a highlight entry with `col_end = -1` (end of line).
---
---@param hl_group string Highlight group to apply
function B:hl_line(hl_group)
	self.hls[#self.hls + 1] = { #self.lines - 1, hl_group, 0, -1 }
end

return B
