---@file lua/langs/markdown/keymaps/init.lua
---@description Markdown buffer-local keymaps entry point.
---@module "langs.markdown.keymaps"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12
---
---@see langs.markdown Markdown language module
---@see core.keymaps Buffer-local keymap registration API

require("langs.markdown.keymaps.content")
require("langs.markdown.keymaps.obsidian")

return {}
