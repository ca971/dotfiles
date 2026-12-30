--- @module "core.fonts"
--- @description Font configuration with cross-platform fallback chains.
--- Manages primary font family, fallback fonts, font features,
--- and platform-specific adjustments. Ensures consistent rendering
--- across Linux, macOS, Windows, and BSD.
--- @author WezTerm Enterprise Config
--- @license MIT
--- @copyright 2025-2026

local FontSpec = require("core.font_spec")
local Guard = require("lib.guard")
local LoggerModule = require("lib.logger")
local Settings = require("core.settings")

--- @class Fonts
--- @field _VERSION string Module version
local Fonts = {
  _VERSION = "1.0.0",
}

--- @type Logger
local _log = nil

--- Lazy logger.
--- @return Logger
local function get_log()
  if not _log then
    _log = LoggerModule.create("fonts")
  end
  return _log
end

---------------------------------------------------------------------------
-- Font family presets
---------------------------------------------------------------------------

--- @type table<string, table>
--- Popular programming font presets with recommended settings.
local FONT_PRESETS = {
  ["JetBrains Mono"] = {
    harfbuzz_features = { "calt=1", "clig=1", "liga=1", "zero=1" },
    weight = "Regular",
    line_height = 1.2,
  },
  ["Fira Code"] = {
    harfbuzz_features = { "calt=1", "liga=1", "zero=1", "ss01=1" },
    weight = "Regular",
    line_height = 1.2,
  },
  ["Cascadia Code"] = {
    harfbuzz_features = { "calt=1", "liga=1", "ss01=1" },
    weight = "Regular",
    line_height = 1.2,
  },
  ["Iosevka"] = {
    harfbuzz_features = { "calt=1", "liga=1" },
    weight = "Regular",
    line_height = 1.3,
  },
  ["Victor Mono"] = {
    harfbuzz_features = { "calt=1", "liga=1", "ss01=1" },
    weight = "Regular",
    line_height = 1.2,
  },
  ["Monaspace Neon"] = {
    harfbuzz_features = { "calt=1", "liga=1", "dlig=1", "ss01=1", "ss02=1" },
    weight = "Regular",
    line_height = 1.2,
  },
  ["Comic Code"] = {
    harfbuzz_features = { "calt=1", "liga=1" },
    weight = "Regular",
    line_height = 1.2,
  },
  ["Berkeley Mono"] = {
    harfbuzz_features = { "calt=1", "liga=1" },
    weight = "Regular",
    line_height = 1.2,
  },
}

---------------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------------

--- Build the WezTerm font configuration table.
--- Uses the generated shared font specification (core.font_spec) and
--- applies settings/local overrides and platform adjustments.
--- @param wezterm table The wezterm module reference
--- @param platform_info? table Platform detection info
--- @return table config Font-related config keys to merge
function Fonts.build(wezterm, platform_info)
  Guard.is_table(wezterm, "wezterm")
  platform_info = platform_info or {}

  local family = Settings.get("font.family", FontSpec.family)
  local size = Settings.get("font.size", FontSpec.size)
  local line_height = Settings.get("font.line_height", 1.2)
  local cell_width = Settings.get("font.cell_width", 1.0)
  local fallbacks = Settings.get("font.fallback_families", FontSpec.fallbacks)
  local harfbuzz = Settings.get("font.harfbuzz_features", FontSpec.features)

  -- Apply preset features if available and no explicit features were given.
  local preset = FONT_PRESETS[family]
  if preset then
    if #harfbuzz == 0 then
      harfbuzz = preset.harfbuzz_features
    end
    get_log():debug("Font preset applied", { family = family })
  end

  -- Weight faces come from the generated spec; font.weights can override
  -- individual entries, and font.weight/bold_weight remain honoured for
  -- backwards compatibility.
  local weights = {}
  for key, entry in pairs(FontSpec.weights) do
    weights[key] = { weight = entry.weight, italic = entry.italic }
  end
  local weight_overrides = Settings.get("font.weights", {})
  if type(weight_overrides) == "table" then
    for key, entry in pairs(weight_overrides) do
      if type(entry) == "table" then
        weights[key] = weights[key] or {}
        if entry.weight then
          weights[key].weight = entry.weight
        end
        if entry.italic ~= nil then
          weights[key].italic = entry.italic
        end
      end
    end
  end
  local regular_weight = Settings.get("font.weight", weights.regular.weight)
  local bold_weight = Settings.get("font.bold_weight", weights.bold.weight)

  --- Build a primary+fallback font list for one weight/italic face.
  --- @param weight string|number WezTerm font weight
  --- @param italic boolean Whether to request the italic face
  --- @return table[] list Font candidates for wezterm.font_with_fallback
  local function build_list(weight, italic)
    local list = {}
    local primary = {
      family = family,
      weight = weight,
      harfbuzz_features = harfbuzz,
    }
    if italic then
      primary.italic = true
    end
    list[1] = primary
    for _, fallback_family in ipairs(fallbacks) do
      local entry = { family = fallback_family, weight = weight }
      if italic then
        entry.italic = true
      end
      list[#list + 1] = entry
    end
    return list
  end

  local font_rules = {
    {
      intensity = "Bold",
      italic = false,
      font = wezterm.font_with_fallback(build_list(bold_weight, false)),
    },
    {
      intensity = "Normal",
      italic = true,
      font = wezterm.font_with_fallback(build_list(weights.italic.weight, true)),
    },
    {
      intensity = "Bold",
      italic = true,
      font = wezterm.font_with_fallback(build_list(weights.bold_italic.weight, true)),
    },
    {
      intensity = "Half",
      italic = false,
      font = wezterm.font_with_fallback(build_list(weights.light.weight, false)),
    },
    {
      intensity = "Half",
      italic = true,
      font = wezterm.font_with_fallback(build_list(weights.light_italic.weight, true)),
    },
  }

  local config = {
    font = wezterm.font_with_fallback(build_list(regular_weight, false)),
    font_size = size,
    line_height = line_height,
    cell_width = cell_width,
    freetype_load_target = Settings.get("font.freetype_load_target", "Light"),
    freetype_render_target = Settings.get("font.freetype_render_target", "HorizontalLcd"),
    font_rules = font_rules,
  }

  get_log():info("Font configuration built", {
    family = family,
    size = tostring(size),
    weight = tostring(regular_weight),
    bold_weight = tostring(bold_weight),
    fallbacks = tostring(#fallbacks),
  })

  return config
end

--- Get the list of available font presets.
--- @return table<number, string> presets Array of preset font family names
function Fonts.list_presets()
  local names = {}
  for name, _ in pairs(FONT_PRESETS) do
    names[#names + 1] = name
  end
  table.sort(names)
  return names
end

--- Get preset details for a specific font family.
--- @param family string The font family name
--- @return table|nil preset The preset details or nil
function Fonts.get_preset(family)
  return FONT_PRESETS[family]
end

return Fonts
