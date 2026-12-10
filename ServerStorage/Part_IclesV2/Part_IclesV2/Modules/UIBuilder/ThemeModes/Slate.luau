--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Slate  -  theme mode for a neutral, compact tool panel: type names on filled bands, groups
    split by hairlines, chevrons on the left, monospace numbers, a checkbox for on/off, and
    fields that gain an outline only on hover or focus.
    Returns { Id, Structure, Metrics, derive }. Surfaces keep the panel's hue at low chroma, so
    the theme shows in the type band, the checkbox and the focus ring.
]]

local Slate = {}

Slate.Id = "Slate"

Slate.Structure = {
    ChevronSide = "Left",
    TypeHeader = "Band",
    TypeRule = 0,
    GroupDivider = true,
    FieldOutline = "Hover",
    Toggle = "Check",
    NumberFont = "Mono",
    TitleFont = "Body",
    TypeFont = "Theme",
    TitleBarFill = false,
    AxisOutline = true,
    RowHover = true,
    Shadow = true,
    TitleWeight = Enum.FontWeight.SemiBold,
    TypeWeight = Enum.FontWeight.Bold,
    GroupWeight = Enum.FontWeight.SemiBold,
    LabelWeight = Enum.FontWeight.Medium,
    ValueWeight = Enum.FontWeight.Medium
}

-- Solid surfaces and strokes.
Slate.Surface = { PanelAlpha = 0, BlobAlpha = 0, BorderAlpha = 0 }

-- Offsets at UI scale 1, keyed by the theme's text size.
Slate.Metrics = {
    [12] = {
        Text = 12,
        TitleText = 16,
        TypeText = 12,
        GroupText = 12,
        TitleBar = 32,
        Search = 24,
        TypeHead = 28,
        GroupHead = 28,
        Row = 24,
        RowGap = 4,
        RowIndent = 20,
        LabelWidth = 88,
        LabelGap = 4,
        PanelPad = 8,
        FieldPad = 8,
        GroupBodyTop = 0,
        GroupGap = 0,
        OpenGroupGap = 8,
        TypeGap = 8,
        Corner = 4,
        BigCorner = 8,
        Swatch = 16,
        ToggleWidth = 16,
        ToggleHeight = 16,
        Knob = 12,
        AxisPill = 20,
        IconSlot = 24
    },
    [16] = {
        Text = 16,
        TitleText = 20,
        TypeText = 16,
        GroupText = 16,
        TitleBar = 36,
        Search = 28,
        TypeHead = 32,
        GroupHead = 32,
        Row = 28,
        RowGap = 4,
        RowIndent = 20,
        LabelWidth = 88,
        LabelGap = 4,
        PanelPad = 8,
        FieldPad = 8,
        GroupBodyTop = 0,
        GroupGap = 0,
        OpenGroupGap = 8,
        TypeGap = 8,
        Corner = 4,
        BigCorner = 8,
        Swatch = 16,
        ToggleWidth = 20,
        ToggleHeight = 20,
        Knob = 16,
        AxisPill = 20,
        IconSlot = 20
    }
}

-- OKLCH lightness per role: dark themes read up from the panel, light themes read down.
local DARK = { Primary = 0.96, Label = 0.87, Secondary = 0.77, Disabled = 0.58, Accent = 0.74 }
local LIGHT = { Primary = 0.22, Label = 0.36, Secondary = 0.45, Disabled = 0.62, Accent = 0.50 }

function Slate.derive(inputs, ColorMath)
    local light = ColorMath.isLight(inputs.panel)
    local panelLightness, panelChroma, panelHue = ColorMath.toOklch(inputs.panel)
    local _, textChroma, textHue = ColorMath.toOklch(inputs.text)
    local _, accentChroma, accentHue = ColorMath.toOklch(inputs.accent)

    local base = light and math.clamp(panelLightness, 0.92, 0.98) or math.clamp(panelLightness, 0.20, 0.30)
    local direction = light and -1 or 1
    local surfaceChroma = math.min(panelChroma * 0.6, 0.035)
    local bandChroma = math.min(accentChroma * 0.5, 0.045)
    local tone = light and LIGHT or DARK

    -- Surface `delta` lightness steps away from the panel, toward the text.
    local function surface(delta)
        return ColorMath.fromOklch(base + direction * delta, surfaceChroma, panelHue)
    end

    local panel = surface(0)
    local field = surface(0.06)
    local fieldHover = surface(0.09)
    local band = ColorMath.fromOklch(base + direction * 0.05, bandChroma, accentHue)

    local primary = ColorMath.fromOklch(tone.Primary, math.min(textChroma * 0.2, 0.02), textHue)
    local label =
        ColorMath.oklchWithContrast(tone.Label, math.min(textChroma * 0.25, 0.025), textHue, { panel }, 7, light)
    local secondary = ColorMath.oklchWithContrast(tone.Secondary, math.min(textChroma * 0.3, 0.03), textHue, {
        panel,
        band,
        fieldHover
    }, 4.5, light)
    local disabled = ColorMath.fromOklch(tone.Disabled, math.min(textChroma * 0.3, 0.03), textHue)
    local accent =
        ColorMath.oklchWithContrast(tone.Accent, math.min(accentChroma, 0.13), accentHue, { panel, field }, 3, light)

    return {
        Panel = panel,
        Header = panel,
        Band = band,
        Field = field,
        FieldHover = fieldHover,
        Selected = surface(0.13),
        Sunken = ColorMath.fromOklch(base - 0.03, surfaceChroma, panelHue),
        TextPrimary = primary,
        TextHeading = primary,
        TextLabel = label,
        TextSecondary = secondary,
        TextDisabled = disabled,
        Outline = field,
        OutlineHover = surface(0.17),
        Focus = accent,
        Divider = surface(0.10),
        Rule = surface(0.10),
        PanelStroke = surface(0.10),
        Accent = accent,
        OnAccent = panel,
        ToggleOn = accent,
        ToggleOff = surface(0.36),
        KnobOn = panel,
        KnobOff = secondary
    }
end

return Slate
