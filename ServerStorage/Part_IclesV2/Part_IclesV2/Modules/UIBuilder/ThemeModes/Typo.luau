--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Typo  -  theme mode where headings carry the structure: type names are large in the theme
    font and hue, group names are semibold, and fields are filled boxes with a neutral outline.
    Returns { Id, Structure, Metrics, derive }. derive(inputs, ColorMath) maps the theme inputs
    (panel, field, accent, text) to colour roles; ThemeModes/init.luau adds the shared roles.
]]

local Typo = {}

Typo.Id = "Typo"

Typo.Structure = {
    ChevronSide = "Right",
    TypeHeader = "Plain",
    -- Thickness in screen pixels of the rule between type sections.
    TypeRule = 2,
    GroupDivider = true,
    FieldOutline = "Always",
    Toggle = "Switch",
    NumberFont = "Body",
    TitleFont = "Theme",
    TypeFont = "Theme",
    TitleBarFill = true,
    AxisOutline = true,
    RowHover = true,
    Shadow = false,
    TitleWeight = Enum.FontWeight.SemiBold,
    TypeWeight = Enum.FontWeight.SemiBold,
    GroupWeight = Enum.FontWeight.SemiBold,
    LabelWeight = Enum.FontWeight.Regular,
    ValueWeight = Enum.FontWeight.Medium
}

-- Solid surfaces and strokes.
Typo.Surface = { PanelAlpha = 0, BlobAlpha = 0, BorderAlpha = 0 }

-- Offsets at UI scale 1, keyed by the theme's text size. All multiples of 4 except the
-- knob inset.
Typo.Metrics = {
    [12] = {
        Text = 12,
        TitleText = 16,
        TypeText = 16,
        GroupText = 12,
        TitleBar = 32,
        Search = 24,
        TypeHead = 28,
        GroupHead = 24,
        Row = 24,
        RowGap = 4,
        RowIndent = 0,
        LabelWidth = 80,
        LabelGap = 8,
        PanelPad = 8,
        FieldPad = 8,
        GroupBodyTop = 4,
        GroupGap = 4,
        OpenGroupGap = 8,
        TypeGap = 8,
        Corner = 6,
        BigCorner = 10,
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
        TitleBar = 32,
        Search = 28,
        TypeHead = 32,
        GroupHead = 28,
        Row = 28,
        RowGap = 4,
        RowIndent = 0,
        LabelWidth = 96,
        LabelGap = 8,
        PanelPad = 8,
        FieldPad = 8,
        GroupBodyTop = 4,
        GroupGap = 4,
        OpenGroupGap = 8,
        TypeGap = 8,
        Corner = 6,
        BigCorner = 10,
        Swatch = 20,
        ToggleWidth = 36,
        ToggleHeight = 20,
        Knob = 16,
        AxisPill = 20,
        IconSlot = 20
    }
}

-- Contrast floors against the surfaces each role sits on.
local FLOOR = {
    Primary = 12,
    Label = 7,
    Secondary = 5.5,
    Heading = 4.5,
    Disabled = 3.2,
    Control = 3.1,
    Accent = 3.1,
    Subtle = 1.6
}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- A saved field colour is kept only when it stands apart from the panel on the readable
-- side.
local function resolveField(inputs, light, ColorMath)
    local field = inputs.field
    local panel = inputs.panel
    local wrongSide = (not light) and ColorMath.luminance(field) < ColorMath.luminance(panel)
    if ColorMath.contrast(field, panel) >= 1.2 and not wrongSide then
        return field
    end
    local hue, saturation = panel:ToHSV()
    return ColorMath.solveTone(hue, saturation * 0.9, { panel }, 1.25, light)
end

-- Heading hue comes from the text colour when it has colour, otherwise from the accent.
local function resolveHeading(inputs, surfaces, light, ColorMath)
    local _, textChroma = ColorMath.toOklch(inputs.text)
    local source = textChroma >= 0.04 and inputs.text or inputs.accent
    local _, chroma, hue = ColorMath.toOklch(source)
    local lightness = light and 0.45 or 0.80
    return ColorMath.oklchWithContrast(lightness, math.min(chroma, 0.12), hue, surfaces, FLOOR.Heading, light)
end

function Typo.derive(inputs, ColorMath)
    local panel = inputs.panel
    local light = ColorMath.isLight(panel)
    local field = resolveField(inputs, light, ColorMath)
    local header = ColorMath.mix(panel, field, 0.5)
    local surfaces = { panel, field, header }

    local textHue, textSaturation = inputs.text:ToHSV()
    local accentHue, accentSaturation = inputs.accent:ToHSV()

    local primary = ColorMath.solveTone(textHue, textSaturation * 0.25, surfaces, FLOOR.Primary, light)
    local secondary = ColorMath.solveTone(textHue, textSaturation * 0.55, surfaces, FLOOR.Secondary, light)
    local disabled = ColorMath.solveTone(textHue, textSaturation * 0.45, surfaces, FLOOR.Disabled, light)
    local label = ColorMath.backOff(primary, panel, 0.28, FLOOR.Label, { panel })
    local heading = resolveHeading(inputs, { panel, header }, light, ColorMath)

    local borderControl =
        ColorMath.solveTone(accentHue, math.min(accentSaturation * 0.6, 0.45), { panel, header }, FLOOR.Control, light)
    local borderSubtle =
        ColorMath.solveTone(accentHue, math.min(accentSaturation * 0.5, 0.35), { panel }, FLOOR.Subtle, light)

    local accent = inputs.accent
    if ColorMath.minContrast(accent, { panel, field }) < FLOOR.Accent then
        accent = ColorMath.solveTone(accentHue, accentSaturation, { panel, field }, FLOOR.Accent, light)
    end
    local onAccent = panel
    if ColorMath.contrast(panel, accent) < 4.5 then
        onAccent = ColorMath.contrast(BLACK, accent) > ColorMath.contrast(WHITE, accent) and BLACK or WHITE
    end

    local knobOn = panel
    if ColorMath.contrast(panel, heading) < 3 then
        knobOn = ColorMath.contrast(BLACK, heading) > ColorMath.contrast(WHITE, heading) and BLACK or WHITE
    end
    -- The focus ring sits on the field, where the heading hue can be too close.
    local focus = heading
    if ColorMath.contrast(focus, field) < 3 then
        focus = primary
    end

    return {
        Panel = panel,
        Header = header,
        Band = panel,
        Field = field,
        FieldHover = ColorMath.mix(field, primary, 0.08),
        Selected = ColorMath.mix(field, accent, 0.28),
        Sunken = ColorMath.mix(panel, BLACK, light and 0.08 or 0.35),
        TextPrimary = primary,
        TextHeading = heading,
        TextLabel = label,
        TextSecondary = secondary,
        TextDisabled = disabled,
        Outline = ColorMath.mix(field, primary, 0.12),
        OutlineHover = borderControl,
        Focus = focus,
        Divider = borderSubtle,
        Rule = borderSubtle,
        PanelStroke = borderSubtle,
        Accent = accent,
        OnAccent = onAccent,
        ToggleOn = heading,
        ToggleOff = field,
        KnobOn = knobOn,
        KnobOff = secondary
    }
end

return Typo
