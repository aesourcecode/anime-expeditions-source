--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Shannon  -  theme mode with a calm, editorial look: warm surfaces a few shades apart, titles
    in the theme font, hairlines drawn in the text colour, raised fields, and one accent on
    screen (the switch). Ships with the Shannon Dark and Shannon Light presets.
    Returns { Id, Structure, Metrics, derive }. Every colour is a blend of the panel, the text
    colour, black and white, so custom themes keep working.
]]

local Shannon = {}

Shannon.Id = "Shannon"

Shannon.Structure = {
    ChevronSide = "Right",
    TypeHeader = "Plain",
    -- Hairline between type sections.
    TypeRule = 1,
    GroupDivider = true,
    FieldOutline = "Always",
    Toggle = "Switch",
    NumberFont = "Body",
    TitleFont = "Theme",
    TypeFont = "Theme",
    TitleBarFill = false,
    AxisOutline = true,
    RowHover = true,
    Shadow = true,
    TitleWeight = Enum.FontWeight.Regular,
    TypeWeight = Enum.FontWeight.Regular,
    GroupWeight = Enum.FontWeight.Medium,
    LabelWeight = Enum.FontWeight.Regular,
    ValueWeight = Enum.FontWeight.Regular
}

-- Solid surfaces and strokes.
Shannon.Surface = { PanelAlpha = 0, BlobAlpha = 0, BorderAlpha = 0 }

-- Offsets at UI scale 1, keyed by the theme's text size.
Shannon.Metrics = {
    [12] = {
        Text = 12,
        TitleText = 16,
        TypeText = 16,
        GroupText = 12,
        TitleBar = 40,
        Search = 28,
        TypeHead = 32,
        GroupHead = 24,
        Row = 24,
        RowGap = 4,
        RowIndent = 0,
        LabelWidth = 80,
        LabelGap = 8,
        PanelPad = 12,
        FieldPad = 8,
        GroupBodyTop = 4,
        GroupGap = 12,
        OpenGroupGap = 0,
        TypeGap = 16,
        Corner = 8,
        BigCorner = 12,
        Swatch = 16,
        ToggleWidth = 28,
        ToggleHeight = 16,
        Knob = 12,
        AxisPill = 20,
        IconSlot = 20
    },
    [16] = {
        Text = 16,
        TitleText = 20,
        TypeText = 20,
        GroupText = 16,
        TitleBar = 44,
        Search = 32,
        TypeHead = 36,
        GroupHead = 28,
        Row = 28,
        RowGap = 4,
        RowIndent = 0,
        LabelWidth = 88,
        LabelGap = 8,
        PanelPad = 12,
        FieldPad = 8,
        GroupBodyTop = 4,
        GroupGap = 12,
        OpenGroupGap = 0,
        TypeGap = 16,
        Corner = 8,
        BigCorner = 12,
        Swatch = 20,
        ToggleWidth = 36,
        ToggleHeight = 20,
        Knob = 16,
        AxisPill = 20,
        IconSlot = 20
    }
}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- The theme's text colour is used as is once it reaches this contrast on the canvas.
local PRIMARY_FLOOR = 12

function Shannon.derive(inputs, ColorMath)
    local canvas = inputs.panel
    local light = ColorMath.isLight(canvas)

    local field = light and WHITE or ColorMath.mix(canvas, WHITE, 0.046)
    local hover = ColorMath.mix(canvas, BLACK, light and 0.02 or 0.18)
    local pressed = ColorMath.mix(canvas, BLACK, light and 0.04 or 0.47)

    local primary = inputs.text
    if ColorMath.minContrast(primary, { canvas, field }) < PRIMARY_FLOOR then
        local hue, saturation = inputs.text:ToHSV()
        primary = ColorMath.solveTone(hue, saturation * 0.55, { canvas, field }, PRIMARY_FLOOR, light)
    end

    local label = ColorMath.backOff(primary, canvas, light and 0.18 or 0.27, 7, { canvas, hover })
    local secondary = ColorMath.backOff(primary, canvas, light and 0.41 or 0.45, 4.5, { canvas, field, hover })
    local disabled = ColorMath.backOff(primary, canvas, 0.62, 3, { canvas, field })

    -- The accent steps toward the text colour until it stands out from the canvas.
    local accent = inputs.accent
    for _ = 1, 60 do
        if ColorMath.contrast(accent, canvas) >= 3 then
            break
        end
        accent = ColorMath.mix(accent, primary, 0.05)
    end
    local knobOn = ColorMath.contrast(WHITE, accent) >= 3 and WHITE or canvas

    local hairline = ColorMath.mix(canvas, primary, 0.15)

    return {
        Panel = canvas,
        Header = canvas,
        Band = canvas,
        Field = field,
        FieldHover = hover,
        Selected = pressed,
        Sunken = pressed,
        TextPrimary = primary,
        TextHeading = primary,
        TextLabel = label,
        TextSecondary = secondary,
        TextDisabled = disabled,
        Outline = ColorMath.mix(field, primary, 0.15),
        OutlineHover = ColorMath.mix(field, primary, 0.30),
        Focus = ColorMath.mix(field, primary, 0.70),
        Divider = hairline,
        Rule = hairline,
        PanelStroke = hairline,
        Accent = accent,
        OnAccent = knobOn,
        ToggleOn = accent,
        ToggleOff = light and ColorMath.mix(canvas, BLACK, 0.07) or pressed,
        KnobOn = knobOn,
        KnobOff = secondary
    }
end

return Shannon
