--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ThemeModes  -  the selectable looks of the plugin UI: Typo, Slate, Shannon and Classic, and
    Custom: one of the first three ("based on") with the theme's own roles, structure and metrics on
    top (ThemeSchema's custom settings).
      ThemeModes.ORDER, DEFAULT, TEXT_SIZES, DEFAULT_TEXT_SIZE
      ThemeModes.get(id)             mode table; an unknown id gives the default mode
      ThemeModes.textSize(value)     a supported text size, else the default
      ThemeModes.resolve(inputs, id, textSize, custom)   { Id, Base, Structure, Metrics, Surface, Roles }
        custom (for Custom): { base, roles = { Role = Color3 }, structure = {...}, metrics = {...} }
      ThemeModes.turnHue(roles, degrees), ThemeModes.ColorMath, ThemeModes.Invert
    Inputs are the saved theme colours { panel, field, accent, text, slider, scrollBar }. Roles are
    derived on every call and never saved. Constants fills T and LAYOUT from the result.
]]

local ColorMath = require(script.ColorMath)

local ThemeModes = {}

local MODES = {
    Typo = require(script.Typo),
    Slate = require(script.Slate),
    Shannon = require(script.Shannon),
    Classic = require(script.Classic)
}

-- Custom has no tables of its own: resolve builds them from its base mode.
local CUSTOM = { Id = "Custom" }
-- Classic draws through its own builders, so it is no base for Custom.
local CUSTOM_BASES = { Typo = true, Slate = true, Shannon = true }

ThemeModes.ColorMath = ColorMath
ThemeModes.Invert = require(script.Invert)
ThemeModes.ORDER = { "Typo", "Slate", "Shannon", "Classic", "Custom" }
ThemeModes.DEFAULT = "Shannon"
-- Only multiples of 4 draw on whole pixels at the base UI scale (1.25, the settings box's
-- 100%).
ThemeModes.TEXT_SIZES = { 12, 16 }
ThemeModes.DEFAULT_TEXT_SIZE = 16

-- Status hues with the saturation each is solved at.
local STATUS = {
    Success = { color = Color3.fromRGB(139, 195, 74), saturation = 0.62 },
    Warning = { color = Color3.fromRGB(224, 160, 64), saturation = 0.70 },
    Danger = { color = Color3.fromRGB(238, 100, 100), saturation = 0.58 }
}
local STATUS_FLOOR = 4.6
local FILL_FLOOR = 3.1

function ThemeModes.get(id)
    if id == "Custom" then
        return CUSTOM
    end
    return MODES[id] or MODES[ThemeModes.DEFAULT]
end

-- A copy of `base` with `over`'s keys on top; `base` itself when there is nothing over
-- it.
local function overlay(base, over)
    if not over or next(over) == nil then
        return base
    end
    local out = table.clone(base)
    for key, value in pairs(over) do
        out[key] = value
    end
    return out
end

function ThemeModes.textSize(value)
    for _, size in ipairs(ThemeModes.TEXT_SIZES) do
        if size == value then
            return size
        end
    end
    return ThemeModes.DEFAULT_TEXT_SIZE
end

-- A saved fill colour is kept when it stands out from `background`, otherwise it is
-- re-solved.
local function resolveFill(saved, background, light)
    if ColorMath.contrast(saved, background) >= FILL_FLOOR then
        return saved
    end
    local hue, saturation = saved:ToHSV()
    return ColorMath.solveTone(hue, saturation, { background }, FILL_FLOOR, light)
end

-- Roles the modes share unless a mode sets its own: status colours and the slider /
-- scrollbar fills.
local function addSharedRoles(roles, inputs)
    local light = ColorMath.isLight(roles.Panel)
    local surfaces = { roles.Panel, roles.Field, roles.Header }
    for name, status in pairs(STATUS) do
        if roles[name] == nil then
            local hue = status.color:ToHSV()
            roles[name] = ColorMath.solveTone(hue, status.saturation, surfaces, STATUS_FLOOR, light)
        end
    end
    if roles.SliderFill == nil then
        roles.SliderFill = resolveFill(inputs.slider, roles.Field, light)
    end
    if roles.ScrollBar == nil then
        roles.ScrollBar = resolveFill(inputs.scrollBar, roles.Panel, light)
    end
end

-- Every role turned `degrees` around the hue circle (ColorMath.turnHue), but the status
-- colours, which keep their meaning (danger stays red). A new table; `roles` is left as
-- it is.
function ThemeModes.turnHue(roles, degrees)
    local turned = {}
    for role, color in pairs(roles) do
        turned[role] = STATUS[role] and color or ColorMath.turnHue(color, degrees)
    end
    return turned
end

function ThemeModes.resolve(inputs, id, textSize, custom)
    local isCustom = id == "Custom"
    local mode = ThemeModes.get(id)
    if isCustom then
        local base = custom and custom.base
        mode = MODES[CUSTOM_BASES[base] and base or ThemeModes.DEFAULT]
    end
    local roles = mode.derive(inputs, ColorMath)
    -- The theme's own roles before the shared ones, which only fill what is still unset.
    if isCustom and custom and custom.roles then
        for role, color in pairs(custom.roles) do
            roles[role] = color
        end
    end
    addSharedRoles(roles, inputs)
    local metrics = mode.Metrics[ThemeModes.textSize(textSize)]
    local structure = mode.Structure
    if isCustom and custom then
        structure = overlay(structure, custom.structure)
        metrics = overlay(metrics, custom.metrics)
    end
    return {
        Id = isCustom and "Custom" or mode.Id,
        Base = mode.Id,
        Structure = structure,
        Metrics = metrics,
        Surface = mode.Surface,
        Roles = roles
    }
end

return ThemeModes
