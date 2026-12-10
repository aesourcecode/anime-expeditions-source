--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Invert  -  a theme's other polarity, for the Theme Editor's Invert: a dark theme's light twin, a
    light theme's dark one. Pure; requires ColorMath.
    A grey (OKLCH chroma under NEUTRAL) moves its lightness along one line: the canvas goes to where a
    twin's canvas sits and the text to the other end, every grey keeping its place between and beyond
    them. A coloured fill (an accent, a lit switch) and the marks drawn on it stay as they are;
    coloured text moves its lightness only as far as it must to keep its contrast on the canvas (at
    most CONTRAST_CAP). Images keep their colours.
      Invert.context(canvas, text) -> { from, to, light, ... }: the canvas, its twin, whether the twin
        is light (text, the theme's text colour, anchors the line; nil guesses it)
      Invert.color(color, context, use) -> Color3      use: "text" (default), "fill" or "keep"
      Invert.roles(roles) -> roles, context            every theme role by its use
]]

local ColorMath = require(script.Parent.ColorMath)

local Invert = {}

-- Under this OKLCH chroma a colour counts as a grey.
local NEUTRAL = 0.06
-- Where a twin's canvas and text land (OKLCH lightness): a light twin's near white and
-- near black, a dark twin's deep grey and near white.
local LIGHT_CANVAS, LIGHT_TEXT = 0.97, 0.22
local DARK_CANVAS, DARK_TEXT = 0.21, 0.94
-- Coloured text keeps the contrast it had on the canvas, up to this.
local CONTRAST_CAP = 7
-- Coloured text that read below this on the canvas was never meant to stand out: it
-- mirrors.
local TEXT_FLOOR = 3

-- How each role is used: a fill keeps its colour when coloured; the rest are text or
-- surfaces (TEXT_FLOOR tells which).
local FILL_ROLES = {
    Accent = true,
    ToggleOn = true,
    SliderFill = true,
    ScrollBar = true,
    Selected = true,
    Focus = true,
    OutlineHover = true
}
-- A mark and the fill it is drawn on: the mark keeps its colour while its fill does, and
-- mirrors with a grey one.
local MARK_ON = { OnAccent = "Accent", KnobOn = "ToggleOn" }

-- A grey's lightness in the twin: on the line through (canvas, its new place) and (text,
-- its new place), which keeps how far apart the theme's greys stand.
local function mirror(lightness, context)
    return math.clamp(context.canvasTo + (lightness - context.canvasFrom) * context.slope, 0, 1)
end

function Invert.context(canvas, text)
    local canvasFrom, chroma, hue = ColorMath.toOklch(canvas)
    local textFrom = text and (ColorMath.toOklch(text)) or 1 - canvasFrom
    local light = not ColorMath.isLight(canvas)
    local canvasTo = light and LIGHT_CANVAS or DARK_CANVAS
    local textTo = light and LIGHT_TEXT or DARK_TEXT
    -- Text as light as the canvas (no theme reads so) gives no line: a plain mirror
    -- instead.
    local slope = math.abs(textFrom - canvasFrom) > 0.05 and (textTo - canvasTo) / (textFrom - canvasFrom) or -1
    local context = { from = canvas, light = light, canvasFrom = canvasFrom, canvasTo = canvasTo, slope = slope }
    context.to = ColorMath.fromOklch(canvasTo, chroma, hue)
    return context
end

function Invert.color(color, context, use)
    if use == "keep" then
        return color
    end
    local lightness, chroma, hue = ColorMath.toOklch(color)
    if chroma < NEUTRAL then
        return ColorMath.fromOklch(mirror(lightness, context), chroma, hue)
    end
    if use == "fill" then
        return color
    end
    local had = ColorMath.contrast(color, context.from)
    if had < TEXT_FLOOR then
        return ColorMath.fromOklch(mirror(lightness, context), chroma, hue)
    end
    return ColorMath.oklchWithContrast(
        lightness,
        chroma,
        hue,
        { context.to },
        math.min(had, CONTRAST_CAP),
        context.light
    )
end

local function isGrey(color)
    local _, chroma = ColorMath.toOklch(color)
    return chroma < NEUTRAL
end

function Invert.roles(roles)
    local context = Invert.context(roles.Panel, roles.TextPrimary)
    local out = {}
    for role, color in pairs(roles) do
        local use = nil
        if FILL_ROLES[role] then
            use = "fill"
        elseif MARK_ON[role] and roles[MARK_ON[role]] and not isGrey(roles[MARK_ON[role]]) then
            use = "keep"
        end
        out[role] = Invert.color(color, context, use)
    end
    return out, context
end

return Invert
