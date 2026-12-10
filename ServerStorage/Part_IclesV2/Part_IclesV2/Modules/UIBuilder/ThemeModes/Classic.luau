--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Classic  -  the classic theme mode: see-through panels, a filled box behind every label and
    header, the theme font for all text at fixed sizes, and text shades taken straight from the
    theme's text colour.
    Returns { Id, Structure, Metrics, Surface, derive }. Nothing is solved for contrast: the saved
    colours are used as they are. Structure.Classic tells widgets to build the classic shapes; the
    text-size option does not apply.
]]

local Classic = {}

Classic.Id = "Classic"

Classic.Structure = {
    Classic = true,
    ChevronSide = "Left",
    TypeHeader = "Blob",
    TypeRule = 0,
    GroupDivider = false,
    FieldOutline = "Always",
    Toggle = "Switch",
    NumberFont = "Theme",
    TitleFont = "Theme",
    TypeFont = "Theme",
    TitleBarFill = false,
    Shadow = false,
    AxisOutline = false,
    RowHover = false,
    TitleWeight = Enum.FontWeight.Regular,
    TypeWeight = Enum.FontWeight.Regular,
    GroupWeight = Enum.FontWeight.Regular,
    LabelWeight = Enum.FontWeight.Regular,
    ValueWeight = Enum.FontWeight.Regular
}

-- Both text sizes share these offsets.
local METRICS = {
    Text = 10,
    TitleText = 12,
    TypeText = 11,
    GroupText = 11,
    TitleBar = 26,
    Search = 20,
    TypeHead = 22,
    GroupHead = 22,
    Row = 22,
    RowGap = 3,
    RowIndent = 0,
    LabelWidth = 78,
    LabelGap = 4,
    PanelPad = 6,
    FieldPad = 4,
    GroupBodyTop = 4,
    GroupGap = 3,
    OpenGroupGap = 4,
    TypeGap = 4,
    Corner = 5,
    BigCorner = 8,
    Swatch = 14,
    ToggleWidth = 28,
    ToggleHeight = 16,
    Knob = 12,
    AxisPill = 18,
    IconSlot = 18
}
Classic.Metrics = { [12] = METRICS, [16] = METRICS }

-- Opacity is the theme's own in this mode; these apply when a theme saved none.
Classic.Surface = { PanelAlpha = 0.15, BlobAlpha = 0.25, BorderAlpha = 0.8, UsesSavedAlpha = true }

-- The default text colour keeps its hand-picked shades.
local DEFAULT_TEXT = Color3.fromRGB(196, 162, 101)
local DEFAULT_SHADES = {
    Bright = Color3.fromRGB(232, 213, 168),
    Muted = Color3.fromRGB(154, 122, 72),
    Dark = Color3.fromRGB(122, 90, 48)
}

local function isDefaultText(color)
    return math.abs(color.R - DEFAULT_TEXT.R) < 0.02
        and math.abs(color.G - DEFAULT_TEXT.G) < 0.02
        and math.abs(color.B - DEFAULT_TEXT.B) < 0.02
end

-- Bright, muted and dark shades of a text colour.
local function textShades(base)
    if isDefaultText(base) then
        return DEFAULT_SHADES.Bright, DEFAULT_SHADES.Muted, DEFAULT_SHADES.Dark
    end
    local hue, saturation, value = base:ToHSV()
    local bright = Color3.fromHSV(hue, math.max(0, saturation * 0.55), math.min(1, value * 1.2))
    local muted = Color3.fromHSV(hue, math.min(1, saturation * 1.15), value * 0.78)
    local dark = Color3.fromHSV(hue, math.min(1, saturation * 1.25), value * 0.62)
    return bright, muted, dark
end

function Classic.derive(inputs)
    local bright, muted, dark = textShades(inputs.text)
    local field = inputs.field
    local highlight = Color3.new(math.min(field.R + 0.08, 1), math.min(field.G + 0.09, 1), math.min(field.B + 0.06, 1))

    return {
        Panel = inputs.panel,
        Header = field,
        Band = field,
        Field = field,
        FieldHover = highlight,
        Selected = highlight,
        Sunken = inputs.panel,
        TextPrimary = bright,
        TextHeading = inputs.text,
        TextLabel = muted,
        TextSecondary = dark,
        TextDisabled = dark,
        Outline = inputs.accent,
        OutlineHover = inputs.accent,
        Focus = inputs.accent,
        Divider = inputs.accent,
        Rule = inputs.accent,
        PanelStroke = inputs.accent,
        Accent = inputs.text,
        OnAccent = inputs.panel,
        ToggleOn = Color3.fromRGB(40, 55, 30),
        ToggleOff = field,
        KnobOn = Color3.fromRGB(139, 195, 74),
        KnobOff = dark,
        Success = Color3.fromRGB(139, 195, 74),
        Warning = Color3.fromRGB(220, 150, 60),
        Danger = Color3.fromRGB(238, 100, 100),
        SliderFill = inputs.slider,
        ScrollBar = inputs.scrollBar
    }
end

return Classic
