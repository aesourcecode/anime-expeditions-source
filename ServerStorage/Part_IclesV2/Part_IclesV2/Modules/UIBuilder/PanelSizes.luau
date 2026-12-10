--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PanelSizes  -  sizes of the floating panels in the theme modes other than Classic, by the
    theme's text size. Classic keeps the sizes written in each panel's own builder.
      PanelSizes.get() -> the table for the current text size
      PanelSizes.of(key) -> a function giving that size now: a builder's width or height that
                            follows the text size in place (Relayout)
      PanelSizes.bottomBarTop() -> how far above the screen's bottom edge the bottom bar starts
]]

local C = require(script.Parent.Constants)

-- Gap between the bottom bar and the screen's bottom edge.
local BAR_MARGIN = 10
-- Classic's bar is 24 tall.
local CLASSIC_BAR_TOP = 34

local SIZES = {
    [12] = {
        HUDTitle = 80,
        HUDLabel = 52,
        Settings = 200,
        SettingsLabel = 96,
        Tools = 168,
        ReDeck = 196,
        ReDeckMin = 112,
        PropertyToolsDeck = 232,
        PropertyToolsHeight = 320,
        Hue = 128,
        HueHeight = 320,
        EmitCode = 280,
        EmitCodeHeight = 220,
        Banner = 168,
        ThemeEditor = 500,
        ThemeEditorLabel = 104,
        ThemeEditorParts = 140,
        ThemeEditorBody = 360,
        TransformMenu = 200,
        DotsMenu = 120,
        Toast = 264,
        ToastHeight = 48,
        Randomizer = 240,
        RandomizerHeight = 400,
        Shortcuts = 320,
        ShortcutsHeight = 420,
        Rename = 220,
        RenameHeight = 220,
        ColorPicker = 200,
        ColorLabel = 68,
        ColorStops = 280,
        StopsMenu = 150,
        Reminder = 360
    },
    [16] = {
        HUDTitle = 104,
        HUDLabel = 64,
        Settings = 240,
        SettingsLabel = 116,
        Tools = 200,
        ReDeck = 224,
        ReDeckMin = 128,
        PropertyToolsDeck = 272,
        PropertyToolsHeight = 380,
        Hue = 136,
        HueHeight = 360,
        EmitCode = 320,
        EmitCodeHeight = 260,
        Banner = 200,
        ThemeEditor = 580,
        ThemeEditorLabel = 132,
        ThemeEditorParts = 168,
        ThemeEditorBody = 440,
        TransformMenu = 248,
        DotsMenu = 148,
        Toast = 328,
        ToastHeight = 56,
        Randomizer = 280,
        RandomizerHeight = 440,
        Shortcuts = 380,
        ShortcutsHeight = 480,
        Rename = 260,
        RenameHeight = 260,
        ColorPicker = 220,
        ColorLabel = 76,
        ColorStops = 300,
        StopsMenu = 184,
        Reminder = 400
    }
}

local PanelSizes = {}

function PanelSizes.get()
    return SIZES[C.T.TextSize] or SIZES[16]
end

function PanelSizes.of(key)
    return function()
        return PanelSizes.get()[key]
    end
end

-- BuildToolbar places the bar here; panels that open above it (Settings, Tools) sit just
-- over this line.
function PanelSizes.bottomBarTop()
    if C.MODE.Structure.Classic then
        return CLASSIC_BAR_TOP
    end
    return C.LAYOUT.Row + BAR_MARGIN
end

return PanelSizes
