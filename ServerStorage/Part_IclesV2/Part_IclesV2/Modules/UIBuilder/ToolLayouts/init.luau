--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ToolLayouts  -  the tool panels laid out for the theme modes other than Classic. Answers to the
    same builder names as ToolPanels (whose own layouts are the Classic ones) and returns the same
    refs, so ToolPanels.builders() hands out either.
      DeckPages   Resize, Retime, Clipboard and Shifter pages, deckLayout
      Panels      Tools menu, Hue, Emit Code, the issues banner
]]

local DeckPages = require(script.DeckPages)
local Panels = require(script.Panels)

local ToolLayouts = {}

for _, part in ipairs({ DeckPages, Panels }) do
    for name, builder in pairs(part) do
        ToolLayouts[name] = builder
    end
end

return ToolLayouts
