<!--
@file        docs/AI-WORKFLOW.md
@description Daily AI coding workflow: CodeCompanion, Sidekick CLI, inline completion, MCP servers, keymaps and security.
@author      ca971
@license     MIT
@since       2027-01-01
@see         docs/NVIM.md, docs/NVIM-AUDIT.md, docs/SECRETS.md
-->

# AI coding workflow

The Neovim configuration uses one primary chat/agent surface
(**CodeCompanion**), one AI CLI/next-edit layer (**Sidekick**), one completion
engine (**blink.cmp**) and one MCP hub (**MCPHub**). Noice is retained only for
the interactive command-line popup; Avante, markdown-preview, Aerial, Edgy and
presenting remain absent, and Snacks remains the single notifier.

## Keymaps

All AI actions live under `<leader>i` (which-key group **AI**):

| Keymap | Action |
| --- | --- |
| `<leader>ia` | CodeCompanion action palette |
| `<leader>ic` | Toggle CodeCompanion chat |
| `<leader>iq` | Close chat |
| `<leader>ih` | Chat history |
| `<leader>ii` | Inline assist |
| `<leader>ie` / `if` / `it` / `id` / `io` / `ir` | Explain / fix / tests / docs / optimize / refactor |
| `<leader>ip` / `<leader>iP` | Cycle / select AI provider |
| `<leader>iH` | CodeCompanion help |
| `<leader>iT` / `<leader>iL` / `<leader>iK` | Sidekick toggle / select / close CLI |
| `<leader>iX` / `<leader>iY` / `<leader>iZ` | Send this / file / selection to AI CLI |
| `<leader>iR` | Sidekick prompt library |
| `<leader>iN` | Toggle Claude CLI directly |
| `<leader>im` / `<leader>iM` | MCPHub / MCPHub logs |
| `<C-.>` | Focus the Sidekick CLI window |

The dashboard exposes the same workflow with `A` (AI Chat), `I` (AI Inline),
`m` (MCP Hub) and `T` (Snacks terminal).

## Models and providers

`settings.lua` is the single source of truth for provider and model defaults:

- `ai.provider` — default provider (`claude`, `openai`, `gemini`, `deepseek`,
  `qwen`, `glm`, `kimi`, `groq`, `openrouter`, `ollama`).
- `ai.models.<provider>` — model id used by CodeCompanion adapters.
- `ai.inline.enabled` — ghost-text completion via blink.cmp; enabled by default
  and backed by the CodeCompanion completion source.
- `ai.ollama.*` — local URL and chat/completion models when using Ollama.

For daily work, use a fast/cheap model for inline completion and commit
messages, and a stronger reasoning model for refactors, reviews and debugging.
Switch providers interactively with `<leader>iP`.

## MCP servers

`mcpservers.json.tmpl` is the tracked template rendered to
`~/.config/nvim/mcpservers.json`. The default allowlist is deliberately small:

- `filesystem` — read/write access limited to `~/dev` and this repository;
- `github` — issues/PRs, authenticated by `GITHUB_PERSONAL_ACCESS_TOKEN`;
- `context7` — up-to-date library documentation;
- `fetch` — fetch web pages;
- `memory` — persistent notes;
- `sequential-thinking` — structured multi-step reasoning.

MCPHub starts with `auto_start = false`; servers start only when a chat
requests tools. Tokens come from `dot-secrets` and are injected into the child
process environment at start; no token is stored in the template or repository.
Keep the allowlist narrow, review tool calls, and never enable a shell server
without an explicit human approval step.

## Project rules and prompts

CodeCompanion auto-discovers `AGENTS.md`, `CLAUDE.md`, `.cursorrules`,
`.clinerules` and `.codecompanion/rules.md`. This repository's `AGENTS.md` is
therefore injected automatically in projects that contain it. Use `/rules` to
insert additional rules and `/tools` to inspect available tools.

## Verification

- `just nvim-check` — 33 core tests, StyLua, luacheck (219 Lua files).
- `just nvim-integration` — locked plugin set and `checkhealth` in a clean HOME.
- `just nvim-startup` — warm/cold startup budgets; AI plugins load lazily.
- Headless checks cover AI keymaps, MCP template JSON, inline defaults and
  filetype pattern hygiene.
