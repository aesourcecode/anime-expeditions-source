--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    UIBuilderConstants
    Theme tokens, layout metrics, fonts, palette and presets: one T, LAYOUT and MODE shared by all.
    T holds the saved theme (Input*, TextAccent, Mode, TextSize, Font, BgImage) and every colour
    derived from it. Constants.refresh() derives the colours and LAYOUT through ThemeModes: at load,
    before each Build, and on every theme edit.
    Aliases filled from the roles: PanelBg = Panel, BlobBg = Field, Border = Outline,
    BrightGold = TextPrimary, Gold = TextHeading, MutedGold = TextLabel, DarkGold = TextSecondary,
    Green = Success, Red = Danger.
]]

local ThemeModes = require(script.Parent.ThemeModes)
local ThemeSchema = require(script.Parent.ThemeSchema)

local Constants = {}

-- Theme presets: the saved inputs each mode derives from; panelAlpha / blobAlpha are
-- Classic's.
Constants.THEME_PRESETS = {
    {
        name = "Default Gold",
        accent = Color3.fromRGB(180, 130, 70),
        bg = Color3.fromRGB(35, 22, 12),
        blob = Color3.fromRGB(30, 18, 10),
        slider = Color3.fromRGB(180, 60, 60),
        scrollBar = Color3.fromRGB(154, 122, 72),
        textAccent = Color3.fromRGB(196, 162, 101),
        panelAlpha = 0.15,
        blobAlpha = 0.25,
        font = "FredokaOne"
    },
    {
        name = "Midnight Blue",
        accent = Color3.fromRGB(100, 140, 200),
        bg = Color3.fromRGB(15, 20, 35),
        blob = Color3.fromRGB(12, 16, 28),
        slider = Color3.fromRGB(80, 120, 200),
        scrollBar = Color3.fromRGB(70, 100, 160),
        textAccent = Color3.fromRGB(160, 185, 220),
        panelAlpha = 0.12,
        blobAlpha = 0.2,
        font = "FredokaOne"
    },
    {
        name = "Crimson Dark",
        accent = Color3.fromRGB(200, 80, 80),
        bg = Color3.fromRGB(30, 15, 15),
        blob = Color3.fromRGB(25, 12, 12),
        slider = Color3.fromRGB(220, 60, 60),
        scrollBar = Color3.fromRGB(160, 70, 70),
        textAccent = Color3.fromRGB(220, 170, 170),
        panelAlpha = 0.15,
        blobAlpha = 0.25,
        font = "FredokaOne"
    },
    {
        name = "Forest Green",
        accent = Color3.fromRGB(100, 170, 80),
        bg = Color3.fromRGB(18, 28, 15),
        blob = Color3.fromRGB(14, 22, 12),
        slider = Color3.fromRGB(80, 160, 60),
        scrollBar = Color3.fromRGB(70, 130, 55),
        textAccent = Color3.fromRGB(170, 210, 150),
        panelAlpha = 0.15,
        blobAlpha = 0.25,
        font = "FredokaOne"
    },
    {
        name = "Pitch Black",
        accent = Color3.fromRGB(200, 200, 200),
        bg = Color3.fromRGB(10, 10, 10),
        blob = Color3.fromRGB(18, 18, 18),
        slider = Color3.fromRGB(255, 255, 255),
        scrollBar = Color3.fromRGB(80, 80, 80),
        textAccent = Color3.fromRGB(220, 220, 220),
        panelAlpha = 0.05,
        blobAlpha = 0.15,
        font = "Montserrat"
    },
    {
        name = "Monochrome",
        accent = Color3.fromRGB(180, 180, 180),
        bg = Color3.fromRGB(30, 30, 30),
        blob = Color3.fromRGB(45, 45, 45),
        slider = Color3.fromRGB(160, 160, 160),
        scrollBar = Color3.fromRGB(100, 100, 100),
        textAccent = Color3.fromRGB(200, 200, 200),
        panelAlpha = 0.1,
        blobAlpha = 0.2,
        font = "RobotoMono"
    },
    {
        name = "Dracula",
        accent = Color3.fromRGB(189, 147, 249),
        bg = Color3.fromRGB(40, 42, 54),
        blob = Color3.fromRGB(50, 52, 66),
        slider = Color3.fromRGB(255, 121, 198),
        scrollBar = Color3.fromRGB(98, 114, 164),
        textAccent = Color3.fromRGB(248, 248, 242),
        panelAlpha = 0.08,
        blobAlpha = 0.2,
        font = "RobotoMono"
    },
    {
        name = "Nord",
        accent = Color3.fromRGB(136, 192, 208),
        bg = Color3.fromRGB(46, 52, 64),
        blob = Color3.fromRGB(59, 66, 82),
        slider = Color3.fromRGB(163, 190, 140),
        scrollBar = Color3.fromRGB(76, 86, 106),
        textAccent = Color3.fromRGB(216, 222, 233),
        panelAlpha = 0.08,
        blobAlpha = 0.2,
        font = "Montserrat"
    },
    {
        name = "Sunset",
        accent = Color3.fromRGB(255, 154, 80),
        bg = Color3.fromRGB(35, 15, 25),
        blob = Color3.fromRGB(45, 20, 30),
        slider = Color3.fromRGB(255, 100, 120),
        scrollBar = Color3.fromRGB(180, 90, 60),
        textAccent = Color3.fromRGB(255, 210, 170),
        panelAlpha = 0.12,
        blobAlpha = 0.22,
        font = "FredokaOne"
    },
    {
        name = "Shannon Dark",
        accent = Color3.fromRGB(217, 119, 87),
        bg = Color3.fromRGB(38, 38, 36),
        blob = Color3.fromRGB(48, 48, 46),
        slider = Color3.fromRGB(217, 119, 87),
        scrollBar = Color3.fromRGB(115, 114, 108),
        textAccent = Color3.fromRGB(250, 249, 245),
        panelAlpha = 0,
        blobAlpha = 0,
        font = "Merriweather"
    },
    {
        name = "Shannon Light",
        accent = Color3.fromRGB(198, 97, 63),
        bg = Color3.fromRGB(250, 249, 245),
        blob = Color3.fromRGB(255, 255, 255),
        slider = Color3.fromRGB(198, 97, 63),
        scrollBar = Color3.fromRGB(176, 174, 165),
        textAccent = Color3.fromRGB(20, 20, 19),
        panelAlpha = 0,
        blobAlpha = 0,
        font = "Merriweather"
    }
}

-- The look T holds before a theme loads, and the preset the built-in modes start from.
Constants.DEFAULT_PRESET = "Shannon Dark"

-- The starting look and the editors' Reset: Ashen Grace, a Custom theme on Shannon
-- (ThemeStore loads it when no theme is saved; ThemeStore.moveToDefaults moves the
-- built-in looks to it once). Its images show to other users only while they are Open Use
-- on Qwinkle's account (docs/themes.md). Made with server/tools/theme-art (docs.luau,
-- encode.sh).
Constants.DEFAULT_THEME_CODE =
    "PIT1.CgtBc2hlbiBHcmFjZQoHUXdpbmtsZQgEGcmzfgkTEQ0JDgwJCcmzfgluYEUJ6OHPCGagAaDsmKOPgBIIAAgCIAEIEAgQGBSoAaABEAEjCDwICMEHExENCRoXEgkXFA8JDgwJCSIeFwk6MSIJCwoHCejhzwnZxI4Jv7WcCY6FcglaVEYJOzQnCYx6UgnJs34JKyYdCTs0JwkrJh0JybN-CRQRDAmznGcJLigfCRQRDAmOhXIJj6h2CdmkQQnCW04JybN-CW5gRagCAAgACAEzDCACCAMIAwgDCAMIA-gCBAgGcCgIKAgc-AJoCGgIZghmCGbrJwn___-DAQkcGRMJCAcGCAAIeBsQlgEIOAgEEBALCToyJgigARMIBvsBCLXci8OtiBbjAwkMCgcIsAHrAQk7NCcbCATjAQkaFhAIeAsIuJW58ID6GxAEECi7AQlKQDAIjAETCAQJ6OHP0wMJbmBFGwgE4wEJbmBF"

function Constants.presetNamed(name)
    for _, preset in ipairs(Constants.THEME_PRESETS) do
        if preset.name == name then
            return preset
        end
    end
    return nil
end

-- Colours alike to the eye: a hex round trip moves a channel by 1/255 at most.
local function sameColor(first, second)
    return first ~= nil
        and second ~= nil
        and math.abs(first.R - second.R) < 0.02
        and math.abs(first.G - second.G) < 0.02
        and math.abs(first.B - second.B) < 0.02
end

-- The preset whose saved colours `colors` (accent, bg, blob, slider, scrollBar) are, or
-- nil.
function Constants.presetMatching(colors)
    for _, preset in ipairs(Constants.THEME_PRESETS) do
        if
            sameColor(colors.accent, preset.accent)
            and sameColor(colors.bg, preset.bg)
            and sameColor(colors.blob, preset.blob)
            and sameColor(colors.slider, preset.slider)
            and sameColor(colors.scrollBar, preset.scrollBar)
        then
            return preset.name
        end
    end
    return nil
end

local DEFAULT_LOOK = Constants.presetNamed(Constants.DEFAULT_PRESET)

Constants.T = {
    -- Saved theme: what the theme editor edits and the theme code stores.
    InputAccent = DEFAULT_LOOK.accent,
    InputBg = DEFAULT_LOOK.bg,
    InputBlob = DEFAULT_LOOK.blob,
    InputSlider = DEFAULT_LOOK.slider,
    InputScrollBar = DEFAULT_LOOK.scrollBar,
    TextAccent = DEFAULT_LOOK.textAccent,
    Mode = ThemeModes.DEFAULT,
    TextSize = ThemeModes.DEFAULT_TEXT_SIZE,
    -- Titles and type names; rows always use the body font.
    Font = Enum.Font[DEFAULT_LOOK.font],
    BodyFont = Enum.Font.BuilderSansMedium,
    -- The whole theme document (ThemeSchema); the engine reads it through
    -- ThemeSchema.value.
    Doc = {},
    -- "" draws no panel image.
    BgImage = "",
    BgImageTransparency = 1,

    -- Saved panel and field see-through (0 = solid). Only the Classic mode uses them.
    InputPanelAlpha = DEFAULT_LOOK.panelAlpha,
    InputBlobAlpha = DEFAULT_LOOK.blobAlpha,
    AxisX = Color3.fromRGB(238, 136, 136),
    AxisY = Color3.fromRGB(136, 238, 136),
    AxisZ = Color3.fromRGB(136, 136, 238)
}

-- Panel geometry that no mode changes. Constants.refresh() adds the active mode's
-- metrics.
Constants.LAYOUT = {
    HudWidth = 164,
    HudX = 12,
    HudY = 12,
    PropsWidth = 280,
    PropsHeight = 520,
    PropsX = 292,
    PropsY = 12,
    SettingsWidth = 200,
    SettingsHeight = 380
}

-- The UIScale that the settings box calls 100%. 1.25 keeps the 4-offset grid on whole
-- pixels.
Constants.BASE_UI_SCALE = 1.25
-- How see-through a solid-panel mode makes its panels while the theme has a background
-- image.
Constants.PANEL_ALPHA_OVER_IMAGE = 0.45
Constants.DEFAULT_UI_SCALE_PERCENT = 90

-- Axis colours before a mode adjusts them for contrast.
Constants.AXIS_BASE = {
    X = Color3.fromRGB(238, 136, 136),
    Y = Color3.fromRGB(136, 238, 136),
    Z = Color3.fromRGB(136, 136, 238)
}

-- Active mode: Id, Structure and Fonts (Custom's family per text role). Widgets read it
-- at build.
Constants.MODE = {}
-- The inversion in force while the theme is inverted (ThemeModes/Invert's context), else
-- nil.
Constants.Inversion = nil
-- The hue turn in degrees, else nil; HueBase is the accent before it. Both set by
-- refresh.
Constants.HueTurn = nil
Constants.HueBase = nil

local BODY_FAMILY = "rbxasset://fonts/families/BuilderSans.json"
local MONO_FAMILY = "rbxasset://fonts/families/BuilderMono.json"
local SOFT_FAMILY = "rbxasset://fonts/families/Nunito.json"

-- The body face at the given weight (rows, labels, buttons): Builder Sans, or Custom's
-- body font.
function Constants.bodyFont(weight)
    local fonts = Constants.MODE.Fonts
    return Font.new(fonts and fonts.body or BODY_FAMILY, weight or Enum.FontWeight.Medium)
end

-- A theme font setting (an Enum.Font name or a family's asset id) as a family; nil when
-- Roblox lacks it.
function Constants.fontFamily(value)
    local id = string.match(value, "^rbxassetid://(%d+)$")
    if id then
        return Font.fromId(tonumber(id)).Family
    end
    local font = ThemeSchema.fontEnum(value)
    if font then
        return Font.fromEnum(font).Family
    end
    return nil
end

-- Custom's font families by text role, from the theme document; nil when it sets none.
local function customFonts(doc)
    local fonts = nil
    for _, role in ipairs(ThemeSchema.FONT_ROLES) do
        local value = ThemeSchema.get(doc, "custom.fonts." .. role)
        local family = value ~= nil and Constants.fontFamily(value) or nil
        if family then
            fonts = fonts or {}
            fonts[role] = family
        end
    end
    return fonts
end

-- Builder Mono keeps digits in columns. It ships Light, Regular and Bold only.
function Constants.monoFont(weight)
    return Font.new(MONO_FAMILY, weight or Enum.FontWeight.Regular)
end

-- Nunito, a rounded face, for chips. Its weights share letter widths, so all are measured
-- with SOFT_MEASURE_FONT (GetTextSize takes an Enum.Font; only Regular has one).
function Constants.softFont(weight)
    return Font.new(SOFT_FAMILY, weight or Enum.FontWeight.Bold)
end
Constants.SOFT_MEASURE_FONT = Enum.Font.Nunito

-- The theme font at the given weight; a family without that weight draws its nearest one.
function Constants.themeFont(weight)
    local base = Font.fromEnum(Constants.T.Font)
    return Font.new(base.Family, weight or Enum.FontWeight.Regular, base.Style)
end

-- Custom's roles, structure and metrics from the theme document, as the modes hold them.
local function customOverrides(doc)
    local custom = type(doc) == "table" and doc.custom
    if type(custom) ~= "table" then
        return nil
    end
    local out = { base = custom.base, roles = {}, structure = {}, metrics = {} }
    for role, hex in pairs(custom.roles or {}) do
        out.roles[role] = Constants.hexToColor3(hex)
    end
    for key, value in pairs(custom.structure or {}) do
        if string.sub(key, -6) == "Weight" then
            out.structure[key] = Enum.FontWeight[value]
        else
            out.structure[key] = value
        end
    end
    for key, value in pairs(custom.metrics or {}) do
        out.metrics[key] = value
    end
    return out
end

-- Between a switch's knob and the ends of its track: WidgetToggle draws it, refresh fits
-- the knob.
local TOGGLE_KNOB_INSET = 2
Constants.TOGGLE_KNOB_INSET = TOGGLE_KNOB_INSET

-- The layout as one string (mode, metrics, structure, Custom's fonts); UpdateTheme relays
-- the UI when it changes.
function Constants.layoutKey()
    local parts = { tostring(Constants.MODE.Id) }
    for _, source in ipairs({ Constants.LAYOUT, Constants.MODE.Structure or {}, Constants.MODE.Fonts or {} }) do
        local keys = {}
        for key in pairs(source) do
            table.insert(keys, key)
        end
        table.sort(keys)
        for _, key in ipairs(keys) do
            table.insert(parts, key .. "=" .. tostring(source[key]))
        end
    end
    return table.concat(parts, ";")
end

function Constants.refresh()
    local T = Constants.T
    local LAYOUT = Constants.LAYOUT
    local resolved = ThemeModes.resolve({
        panel = T.InputBg,
        field = T.InputBlob,
        accent = T.InputAccent,
        text = T.TextAccent,
        slider = T.InputSlider,
        scrollBar = T.InputScrollBar
    }, T.Mode, T.TextSize, T.Mode == "Custom" and customOverrides(T.Doc) or nil)

    T.Mode = resolved.Id
    T.TextSize = ThemeModes.textSize(T.TextSize)
    Constants.MODE.Id = resolved.Id
    Constants.MODE.Base = resolved.Base
    Constants.MODE.Structure = resolved.Structure
    Constants.MODE.Fonts = resolved.Id == "Custom" and customFonts(T.Doc) or nil

    local surface = resolved.Surface
    T.PanelAlpha = surface.UsesSavedAlpha and T.InputPanelAlpha or surface.PanelAlpha
    -- Solid panels would hide the background image (Widgets.attachPanelBackground): with
    -- one they thin out.
    if
        not surface.UsesSavedAlpha
        and (
            T.BgImage ~= "" and T.BgImageTransparency < 1
            or resolved.Id == "Custom" and ThemeSchema.imageLayerShows(T.Doc, "panel")
        )
    then
        T.PanelAlpha = Constants.PANEL_ALPHA_OVER_IMAGE
    end
    T.BlobAlpha = surface.UsesSavedAlpha and T.InputBlobAlpha or surface.BlobAlpha
    T.BorderAlpha = surface.BorderAlpha

    -- Inverted: every role in the other polarity (Skin follows Constants.Inversion); not
    -- in Classic.
    local roles = resolved.Roles
    Constants.Inversion = nil
    if not resolved.Structure.Classic and ThemeSchema.value(T.Doc, "invert") == true then
        roles, Constants.Inversion = ThemeModes.Invert.roles(roles)
    end
    -- Hue: every role but the status colours turned round the hue circle (Skin follows
    -- HueTurn).
    Constants.HueBase = roles.Accent
    Constants.HueTurn = nil
    local turn = not resolved.Structure.Classic and tonumber(ThemeSchema.value(T.Doc, "hue")) or 0
    if turn % 360 ~= 0 then
        roles = ThemeModes.turnHue(roles, turn)
        Constants.HueTurn = turn
    end
    for role, color in pairs(roles) do
        T[role] = color
    end
    T.PanelBg = T.Panel
    T.BlobBg = T.Field
    T.Border = T.Outline
    T.BrightGold = T.TextPrimary
    T.Gold = T.TextHeading
    T.MutedGold = T.TextLabel
    T.DarkGold = T.TextSecondary
    T.Green = T.Success
    T.Red = T.Danger

    -- Classic keeps the base axis colours; other modes lift each to read clearly on a
    -- field.
    local ColorMath = ThemeModes.ColorMath
    local light = ColorMath.isLight(T.Panel)
    for axis, base in pairs(Constants.AXIS_BASE) do
        if resolved.Structure.Classic then
            T["Axis" .. axis] = base
        else
            local _, chroma, hue = ColorMath.toOklch(base)
            T["Axis" .. axis] =
                ColorMath.oklchWithContrast(light and 0.50 or 0.80, math.min(chroma, 0.14), hue, { T.Field }, 5, light)
        end
    end

    for name, value in pairs(resolved.Metrics) do
        LAYOUT[name] = value
    end
    -- One size pair serves both toggle shapes: a knob fits its track, a checkbox is
    -- square, a switch leaves its knob room to slide.
    LAYOUT.Knob = math.min(LAYOUT.Knob, LAYOUT.ToggleHeight - TOGGLE_KNOB_INSET * 2)
    if resolved.Structure.Toggle == "Check" then
        LAYOUT.ToggleWidth = LAYOUT.ToggleHeight
    else
        LAYOUT.ToggleWidth = math.max(LAYOUT.ToggleWidth, LAYOUT.ToggleHeight + LAYOUT.Knob)
    end
    LAYOUT.RowHeight = LAYOUT.Row
    LAYOUT.SectionHead = LAYOUT.GroupHead
    LAYOUT.ContentOffset = LAYOUT.RowIndent + LAYOUT.LabelWidth + LAYOUT.LabelGap
    T.Corner = UDim.new(0, LAYOUT.Corner)
    T.BigCorner = UDim.new(0, LAYOUT.BigCorner)
end

Constants.refresh()

-- Hex conversion, shared with the colour picker.
Constants.color3ToHex = ThemeModes.ColorMath.toHex
Constants.hexToColor3 = ThemeModes.ColorMath.fromHex

-- The title fonts Classic's editor offers: the theme's list, less the names Roblox lacks.
Constants.FONT_OPTIONS = ThemeSchema.offered("font")

Constants.PALETTE = {
    Color3.fromRGB(255, 255, 255),
    Color3.fromRGB(200, 200, 200),
    Color3.fromRGB(140, 140, 140),
    Color3.fromRGB(80, 80, 80),
    Color3.fromRGB(40, 40, 40),
    Color3.fromRGB(20, 20, 20),
    Color3.fromRGB(10, 5, 2),
    Color3.fromRGB(0, 0, 0),
    Color3.fromRGB(255, 60, 60),
    Color3.fromRGB(255, 140, 60),
    Color3.fromRGB(255, 220, 60),
    Color3.fromRGB(140, 255, 60),
    Color3.fromRGB(60, 255, 100),
    Color3.fromRGB(60, 255, 220),
    Color3.fromRGB(60, 180, 255),
    Color3.fromRGB(100, 60, 255),
    Color3.fromRGB(180, 130, 70),
    Color3.fromRGB(140, 80, 40),
    Color3.fromRGB(80, 50, 25),
    Color3.fromRGB(35, 22, 12),
    Color3.fromRGB(180, 60, 60),
    Color3.fromRGB(60, 120, 180),
    Color3.fromRGB(139, 195, 74),
    Color3.fromRGB(196, 162, 101),
    Color3.fromRGB(255, 100, 150),
    Color3.fromRGB(200, 60, 200),
    Color3.fromRGB(120, 60, 200),
    Color3.fromRGB(60, 60, 180),
    Color3.fromRGB(232, 213, 168),
    Color3.fromRGB(154, 122, 72),
    Color3.fromRGB(122, 90, 48),
    Color3.fromRGB(100, 160, 230)
}

return Constants
