--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- BuildPropertiesReactor - Properties panel section for Reactor, built by
-- BuildProperties. Its rows are BuildPropertiesReactorRows.sections(), shared with a mesh
-- part-icle's Reactor group.

local W = require(script.Parent.Widgets)
local reactorRows = require(script.Parent.BuildPropertiesReactorRows)
local BuildPropertiesReactor = {}

function BuildPropertiesReactor.buildSection(scroll, refs)
    refs.ReactorSection, refs.Reactor = W.buildTypeSection(scroll, "Reactors", reactorRows.sections(), 3)
    refs.ReactorSection.Visible = false
end

return BuildPropertiesReactor
