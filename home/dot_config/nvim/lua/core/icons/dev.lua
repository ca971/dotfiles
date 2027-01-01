---@file lua/core/icons/dev.lua
---@description Development tool, tree, arrow, powerline, separator, border, DAP, and misc icons.
---@module "core.icons.dev"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.icons Central icon registry facade

local M = {}

-- DEVELOPMENT TOOLS
--
-- Icons for dev tooling, CI/CD services, cloud providers, and
-- infrastructure. Used in which-key groups, dashboard, and
-- tool-specific plugin configurations.

M.dev = {
	Debug = "󰃤",
	Test = "󰙨",
	Benchmark = "󰓅",
	Build = "󰒲",
	Deploy = "󰗵",
	Database = "󰆼",
	Api = "󰡄",
	Server = "󰒋",
	Cloud = "󰅟",
	Container = "󰡨",
	Kubernetes = "󱃾",
	Terraform = "󱁢",
	Ansible = "󱂚",
	Jenkins = "󰐚",
	Github = "󰊤",
	Gitlab = "󰮠",
	Bitbucket = "󰊲",
	Azure = "󰠅",
	Aws = "󰸏",
	Gcp = "󱇳",
}

-- TREE
--
-- Indent guide and tree structure characters used by neo-tree,
-- aerial.nvim, and any hierarchical view rendering.

M.tree = {
	Indent = "│",
	LastIndent = "└─",
	MiddleIndent = "├─",
	Vertical = "│",
	Explorer = "󰙅",
	Explorer_alt = "󰉓",
}

-- ARROWS
--
-- Directional indicators used in menus, completion popups,
-- breadcrumbs, and fold markers.

M.arrows = {
	Accepted = "",
	ArrowClosed = "",
	ArrowDown = "",
	ArrowLeft = "❮",
	ArrowOpen = "",
	ArrowRight = "❯",
	ChevronRight = ">",
	ChevronRight_alt = "",
	CurvedArrowRight = " ",
	Diamond = "<>",
	DoubleArrowRight = "»",
	DoubleRightArrow_alt = "󰄾",
	SmallArrowRight = "➜",
	SmallArrowDown = "󰅀",
}

-- POWERLINE SEPARATORS
--
-- Powerline-style glyphs for statusline (lualine) and bufferline
-- section separators. Variants: hard (solid), thin (line),
-- round (half-circle), slant (diagonal).

M.powerline = {
	Left = "",
	Right = "",
	Thin_left = "",
	Thin_right = "",
	Round_left = "",
	Round_right = "",
	Round_thin_left = "",
	Round_thin_right = "",
	Slant_left = "",
	Slant_right = "",
	Slant_left_thin = "",
	Slant_right_thin = "",
	Block = "█",
	Half_block = "▌",
}

-- SEPARATORS
--
-- General-purpose separators for UI composition: statusline sections,
-- winbar breadcrumbs, tab dividers, and decorative elements.
-- Includes novelty variants (flame, pixel) for creative themes.

M.separator = {
	Left_hard = "",
	Right_hard = "",
	Left_soft = "",
	Right_soft = "",
	Left_hard_half_circle = "",
	Right_hard_half_circle = "",
	Right_half_circle = "",
	Left_half_circle = "",
	Left_thin = "",
	Right_thin = "",
	Bottom_left = "",
	Bottom_right = "",
	Top_left = "",
	Top_right = "",
	Vertical = "│",
	Horizontal = "─",
	Dot = "󰇙",
	Ellipsis = "…",
	Flame_left = "",
	Flame_right = "",
	Pixel_left = "",
	Pixel_right = "",
	Block = "█",
	Half_block = "▌",
}

-- BORDERS
--
-- Window/float border character sets in Neovim's 8-element format:
-- { top-left, top, top-right, right, bottom-right, bottom, bottom-left, left }
-- Used by every floating window: LSP hover, completion docs, Snacks picker,
-- lazy.nvim, mason.nvim, etc.

M.borders = {
	Rounded = { "╭", "─", "╮", "│", "╯", "─", "╰", "│" },
	Single = { "┌", "─", "┐", "│", "┘", "─", "└", "│" },
	Double = { "╔", "═", "╗", "║", "╝", "═", "╚", "║" },
	Solid = { " ", " ", " ", " ", " ", " ", " ", " " },
}

-- DAP (DEBUG ADAPTER PROTOCOL)
--
-- Breakpoint signs, execution controls, and stepping icons.
-- Used by nvim-dap sign definitions and nvim-dap-ui controls.

M.dap = {
	Breakpoint = "",
	BreakpointCondition = "󰟃",
	BreakpointRejected = "󰃤",
	LogPoint = "󰰰",
	Stopped = "󰁕",
	Pause = "󰏤",
	Play = "󰐊",
	StepInto = "󰆹",
	StepOver = "󰆸",
	StepOut = "󰆷",
	StepBack = "󰆼",
	RunLast = "󰑐",
	Terminate = "󰓛",
	Disconnect = "󰈂",
}

-- MISCELLANEOUS
--
-- Icons that don't fit neatly into other categories or are used
-- for branding and identity (Neovim, Vim, AI, plugin managers).

M.misc = {
	AI = "󰧑",
	Bell = "󰂚",
	Code = "",
	Copilot = " ",
	Ghost = "󰊠",
	Lazy = "󰒲",
	Linux = "󰌽",
	Lock = "󰌾",
	Lsp = "󰄭",
	Apple = "󰀵",
	ManUp = "",
	Mason = "󰇥",
	Neovim = "",
	Robot = "󰚩",
	RunningMan = "🏃",
	Telescope = "",
	Treesitter = "󰔱",
	Vim = "",
	Windows = "󰖳",
	Xmark = "✗",
	Yoga = "🧘",
	Laptop = "💻",
}

return M
