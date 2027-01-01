---@file lua/core/icons/core.lua
---@description Diagnostic, git, completion kind, UI, type, document, and file icons.
---@module "core.icons.core"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.icons Central icon registry facade

local M = {}

-- DIAGNOSTICS
--
-- Used by LSP diagnostic signs, lualine diagnostics component,
-- trouble.nvim, and tiny-inline-diagnostic. Names match
-- vim.diagnostic.severity keys for direct mapping.

M.diagnostics = {
	Error = "",
	Warn = "",
	Hint = "󰌵",
	Info = "",
}

-- GIT
--
-- Used by gitsigns.nvim (signs column), neo-tree (git status),
-- lualine (diff component), neogit, and diffview.

M.git = {
	Added = "",
	Branch = "",
	Commit = "",
	Conflict = "",
	Diff = "",
	Git = "󰊢",
	Ignored = "",
	Logo = "󰊢",
	Modified = "",
	Removed = "",
	Renamed = "󰁔",
	Repo = "󰊢",
	Staged = "",
	Unmerged = "󰘬",
	Unstaged = "",
	Untracked = "",
}

-- LSP KIND (COMPLETION MENU)
--
-- Keys mirror the LSP CompletionItemKind enum names exactly, allowing
-- plugins to use `icons.kinds[item.kind]` without translation.
-- Used by nvim-cmp, blink-cmp, and any completion UI.
-- AI provider entries (Codeium, Copilot, Supermaven, TabNine) are
-- included for AI-assisted completion sources.

M.kinds = {
	Array = "",
	Boolean = "󰨙",
	Class = "󰠱",
	Codeium = "󱜙",
	Color = "󰏘",
	Constant = "󰏿",
	Constructor = "",
	Copilot = " ",
	Enum = "",
	EnumMember = "",
	Event = "",
	Field = "󰜢",
	File = "󰈙",
	Folder = "󰉋",
	Function = "󰊕",
	Interface = "",
	Key = "",
	Keyword = "󰌋",
	Method = "󰆧",
	Module = "",
	Namespace = "",
	Null = "󰟢",
	Number = "",
	Object = "",
	Operator = "󰆕",
	Package = "",
	Property = "󰜢",
	Reference = "󰈇",
	Snippet = "",
	StaticMethod = "",
	String = "",
	Struct = "󰙅",
	Supermaven = "",
	TabNine = "󱜙",
	Text = "󰉿",
	TypeParameter = "󰅲",
	Unit = "󰑭",
	Value = "󰎠",
	Variable = "󰀫",
}

-- UI / GENERAL
--
-- Catch-all category for general-purpose UI elements used across
-- multiple plugins: which-key group icons, dashboard actions,
-- notification titles, floating window decorations, etc.

M.ui = {
	ArrowRight = "󰅂",
	Art = "󰏘",
	BigCircle = "",
	BigUnfilledCircle = "",
	BoldArrowDown = "",
	BoldArrowLeft = "",
	BoldArrowRight = "",
	BoldArrowUp = "",
	BoldClose = "󰅖",
	BoldDividerLeft = "",
	BoldDividerRight = "",
	BoldLineLeft = "▎",
	BoldLineMiddle = "│",
	BookMark = "󰃀",
	Bug = "",
	Calendar = "󰃭",
	Check = "󰄬",
	ChevronRight = "",
	Circle = "",
	Close = "󰅖",
	Code = "󰅩",
	Comment = "󰅺",
	Config = "",
	Copy = "󰆏",
	Couleur = "󰏁",
	Dashboard = "󰕮",
	DividerLeft = "",
	DividerRight = "",
	Dot = "󰇼",
	Ellipsis = "…",
	EmptyFolderOpen = "",
	File = "󰈔",
	Fire = "󰈸",
	Folder = "󰉋",
	FolderClosed = "",
	FolderEmpty = "",
	FolderOpen = "",
	FolderSymlink = "󱅷",
	Gear = "󰒓",
	History = "󰄉",
	Incoming = "󰏷",
	Indicator = "",
	Keyboard = "",
	Keymap = "󰌌",
	Lightbulb = "󰌵",
	LineLeft = "▏",
	LineMiddle = "│",
	List = "󰗚",
	Lock = "󰌾",
	NewFile = "󰝒",
	Note = "󰎚",
	Package = "󰏗",
	Pencil = "󰏫",
	Perf = "󰅒",
	Play = "",
	Plus = "+",
	Project = "󰉏",
	Project_alt = "󰉋",
	Refresh = "󰑐",
	Robot = "󰚩",
	Rocket = "󰓅",
	Search = "",
	Settings = "",
	SignIn = "󰍔",
	SignOut = "󰍓",
	Sleep = "󰒲",
	Square = "",
	Star = "󰓎",
	Tab = "󰓩",
	Table = "󰓫",
	Target = "󰓾",
	Telescope = "󰭎",
	Terminal = "󰞷",
	Text = "󰉿",
	Tree = "󰙅",
	Triangle = "󰳤",
	User = "󰋑",
	Window = "",
	WordWrap = "󰖈",
	Diff = "󰙇",
	Files = "󰉓",
	Unlock = "󰌾",
}

-- DATA STRUCTURE TYPES
--
-- Used for inline type annotations, hover documentation rendering,
-- and data-oriented UI elements (JSON viewers, debugger watches).

M.type = {
	Array = "󰅪",
	Boolean = "",
	Enum = "",
	List = "󰅪",
	Null = "󰟢",
	Number = "󰎠",
	Object = "󰅩",
	String = "󰉿",
	Struct = "",
	Table = "",
}

-- DOCUMENTS
--
-- File and folder operation icons used by neo-tree, oil.nvim,
-- Snacks picker, and file-related notifications.

M.documents = {
	Default = "󰈙",
	Export = "󰮔",
	File = "󰈔",
	FileFind = "󰈞",
	FileTree = "󰙅",
	Files = "󰈚",
	Import = "",
	RootFolderOpened = "",
	Symlink = "",
	SymlinkFolder = "",
	Word = "󰈭",
}

-- FILETYPE
--
-- Format-specific icons for known file types. Used in neo-tree,
-- bufferline, lualine filename component, and dashboard recent files.

M.file = {
	Default = "󰈔",
	Config = "󰒓",
	Json = "",
	Yaml = "",
	Toml = "",
	Xml = "󰗀",
	Markdown = "",
	Readme = "󰈙",
	License = "󰘥",
	Log = "󰗬",
	Lock = "󰌾",
	Env = "󰆆",
	Sql = "󰆼",
	Csv = "󰒈",
	Image = "󰋩",
	Video = "󰕧",
	Audio = "󰎆",
	Archive = "󰪶",
	Pdf = "󰈦",
	Binary = "󱆃",
}

return M
