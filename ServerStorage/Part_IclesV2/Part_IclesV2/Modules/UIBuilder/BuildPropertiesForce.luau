--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- BuildPropertiesForce - Properties panel section for Force, built by BuildProperties.

local W = require(script.Parent.Widgets)
local buildDefs = require(script.Parent.BuildPropertiesDefs)
local BuildPropertiesForce = {}

-- Spawn, Motion and Link are the mesh's own rows (BuildPropertiesDefs.partDefs), so a row
-- added there reaches the Force. LEFT_OUT rows belong to something drawn; RENAMED keys
-- would collide with the Force's own Direction and Turbulence. PropertyInputsForce and
-- PopulateForce read these keys.
local MESH_SECTIONS = { "Spawn", "Motion", "Link" }
local LEFT_OUT = { Orientation = true, ZOffset = true, UseShape = true }
local RENAMED = { Direction = "MoveDirection", Turbulence = "MotionTurbulence" }

-- A mesh section's rows as a Force section, folded until it is wanted.
local function meshSection(partDefs, name)
    for _, section in ipairs(partDefs) do
        if section.name == name then
            local rows = {}
            for _, row in ipairs(section.rows) do
                if not LEFT_OUT[row.key] then
                    row.key = RENAMED[row.key] or row.key
                    table.insert(rows, row)
                end
            end
            return { name = name, collapsed = true, rows = rows }
        end
    end
    return nil
end

function BuildPropertiesForce.buildSection(scroll, refs)
    -- PopulateForce shows the rows a shape uses; the options are TypeDataForce.SHAPES and
    -- KINDS.
    local forceDefs = {
        {
            name = "Emission",
            rows = {
                { key = "Enabled", label = "Enabled", type = "toggle" },
                {
                    key = "EmitMode",
                    label = "Type",
                    type = "dropdown",
                    options = { "Auto", "Burst" },
                    default = "Auto"
                },
                { key = "Rate", label = "Rate", type = "input", default = "2" },
                { key = "Lifetime", label = "Lifetime", type = "input", default = "1, 1", placeholder = "min, max" },
                { key = "Timescale", label = "Timescale", type = "graph" }
            }
        },
        {
            name = "Shape",
            rows = {
                {
                    key = "Shape",
                    label = "Shape",
                    type = "dropdown",
                    options = { "Sphere", "Cone", "Linear", "Vortex" },
                    default = "Sphere"
                },
                {
                    key = "Direction",
                    label = "Direction",
                    type = "dropdown",
                    options = { "Front", "Back", "Top", "Bottom", "Right", "Left" },
                    default = "Front"
                },
                { key = "Range", label = "Range", type = "input", default = "30" },
                { key = "Inner", label = "Inner", type = "input", default = "0" },
                { key = "Width", label = "Width", type = "input", default = "20" },
                { key = "Height", label = "Height", type = "input", default = "20" },
                { key = "Angle", label = "Angle", type = "input", default = "60" }
            }
        },
        {
            name = "Strength",
            rows = {
                {
                    key = "ActsAs",
                    label = "Acts As",
                    type = "dropdown",
                    options = { "Impulse", "Continuous" },
                    default = "Impulse"
                },
                { key = "Strength", label = "Strength", type = "graph" },
                { key = "Falloff", label = "Falloff", type = "input", default = "1", placeholder = "0 to 1" },
                { key = "TravelTime", label = "Travel Time", type = "input", default = "0", placeholder = "seconds" },
                { key = "Lift", label = "Lift", type = "input", default = "0.7" },
                { key = "Spin", label = "Spin", type = "input", default = "1" },
                { key = "Pull", label = "Pull", type = "input", default = "0.5" }
            }
        },
        {
            name = "Variation",
            rows = {
                { key = "Variation", label = "Variation", type = "input", default = "0.2" },
                { key = "Turbulence", label = "Turbulence", type = "input", default = "0" },
                { key = "SizeResponse", label = "Size Response", type = "input", default = "0.5" },
                { key = "Group", label = "Group", type = "input", default = "", placeholder = "all" }
            }
        },
        {
            name = "Ground",
            rows = {
                {
                    key = "After",
                    label = "After",
                    type = "dropdown",
                    options = { "Reactor's", "Stay", "Fade", "Return" },
                    default = "Reactor's"
                },
                { key = "AfterDelay", label = "Delay", type = "input", default = "2", placeholder = "seconds" },
                { key = "Pieces", label = "Pieces", type = "input", default = "0", placeholder = "0 = Reactor's" }
            }
        },
        {
            name = "Cut",
            rows = {
                {
                    key = "Cut",
                    label = "Cut",
                    type = "dropdown",
                    options = { "Off", "Halves", "Pieces", "Band" },
                    default = "Off"
                },
                { key = "PushAlong", label = "Push Along", type = "input", default = "0", placeholder = "studs" },
                { key = "PushApart", label = "Push Apart", type = "input", default = "0", placeholder = "studs" },
                { key = "CutNoise", label = "Noise", type = "input", default = "0", placeholder = "studs" },
                { key = "CutNoiseScale", label = "Noise Scale", type = "input", default = "4", placeholder = "studs" }
            }
        }
    }
    -- A fresh set of mesh rows: the ones the Meshes section was built from are in use.
    local partDefs = buildDefs().partDefs
    for _, name in ipairs(MESH_SECTIONS) do
        local section = meshSection(partDefs, name)
        if section then
            table.insert(forceDefs, section)
        end
    end
    refs.ForceSection, refs.Force = W.buildTypeSection(scroll, "Forces", forceDefs, 3)
    refs.ForceSection.Visible = false
end

return BuildPropertiesForce
