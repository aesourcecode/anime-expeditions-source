--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- BuildPropertiesRocks - Properties panel section for Rocks, built by BuildProperties.

local W = require(script.Parent.Widgets)
local WidgetEvents = require(script.Parent.WidgetEvents)
local BuildPropertiesRocks = {}

local function appendEventsTo(typeRefs, section, typeName)
    if not section then
        return
    end
    local body = section:FindFirstChild("Body") or section
    typeRefs.Events = WidgetEvents.buildEventsSection(body, typeName, 100)
end

function BuildPropertiesRocks.buildSection(scroll, refs)
    local rkDefs = {
        {
            name = "Emission",
            rows = {
                {
                    key = "EmissionMode",
                    label = "Mode",
                    type = "dropdown",
                    options = { "Emit", "Animate" },
                    default = "Emit"
                },
                { key = "AnimateLoop", label = "Loop", type = "toggle" },
                { key = "Enabled", label = "Enabled", type = "toggle" },
                {
                    key = "EmitMode",
                    label = "Type",
                    type = "dropdown",
                    options = { "Auto", "Burst" },
                    default = "Auto"
                },
                { key = "Rate", label = "Rate", type = "input", default = "2" },
                { key = "Lifetime", label = "Lifetime", type = "input", default = "3, 3", placeholder = "min, max" },
                { key = "Linger", label = "Linger", type = "input", default = "0" },
                { key = "Timescale", label = "Timescale", type = "graph" }
            }
        },
        {
            name = "Spawn",
            rows = {
                {
                    key = "BurstMode",
                    label = "Burst Mode",
                    type = "dropdown",
                    options = { "Directional", "Ring" },
                    default = "Directional"
                },
                { key = "ChunkCount", label = "Chunks", type = "input", default = "6, 10", placeholder = "min, max" },
                {
                    key = "ChunkScale",
                    label = "Chunk Scale",
                    type = "input",
                    default = "0.5, 1.5",
                    placeholder = "min, max (of source size)"
                },
                {
                    key = "PosMode",
                    label = "Pos. Mode",
                    type = "dropdown",
                    options = { "Local", "Global" },
                    default = "Local"
                },
                {
                    key = "Pos",
                    label = "Position",
                    type = "axis_input",
                    axes = { "X", "Y", "Z" },
                    placeholder = "min, max",
                    config = {
                        kind = "axis-link",
                        axes = { "PosX", "PosY", "PosZ" },
                        evenAttrs = { X = "PosXEven", Y = "PosYEven", Z = "PosZEven" }
                    }
                }
            }
        },
        -- Hit Per Chunk is an OnHit option; it lives here because the Events section is
        -- shared.
        {
            name = "Motion",
            rows = {
                {
                    key = "Direction",
                    label = "Direction",
                    type = "dropdown",
                    options = { "Top", "Bottom", "Front", "Back", "Left", "Right" },
                    default = "Top"
                },
                {
                    key = "SpreadAngle",
                    label = "SpreadAngle",
                    type = "input",
                    default = "25, 25",
                    placeholder = "x, y (Ring: x = elevation)"
                },
                { key = "Speed", label = "Launch Speed", type = "graph" },
                {
                    key = "Gravity",
                    label = "Gravity",
                    type = "input",
                    default = "196.2, 196.2",
                    placeholder = "min, max studs/s²"
                },
                {
                    key = "Bounciness",
                    label = "Bounciness",
                    type = "input",
                    default = "0.3, 0.5",
                    placeholder = "min, max (0-1)"
                },
                {
                    key = "Friction",
                    label = "Friction",
                    type = "input",
                    default = "0.3, 0.3",
                    placeholder = "min, max (0-1)"
                },
                {
                    key = "TumbleSpeed",
                    label = "Tumble",
                    type = "input",
                    default = "90, 360",
                    placeholder = "min, max deg/s"
                },
                { key = "SinkOut", label = "Sink Out", type = "toggle" },
                { key = "InheritFloor", label = "Inherit Floor", type = "toggle" },
                { key = "HitPerChunk", label = "Hit Per Chunk", type = "toggle" }
            }
        },
        {
            name = "Appearance",
            rows = {
                {
                    key = "Material",
                    label = "Material",
                    type = "dropdown",
                    options = {
                        "Plastic",
                        "SmoothPlastic",
                        "Neon",
                        "Glass",
                        "Metal",
                        "DiamondPlate",
                        "Foil",
                        "Brick",
                        "Concrete",
                        "Granite",
                        "Marble",
                        "Slate",
                        "Wood",
                        "WoodPlanks",
                        "Fabric",
                        "Ice",
                        "Sand",
                        "Grass",
                        "Pebble",
                        "Rock"
                    },
                    default = "Plastic"
                },
                { key = "Color", label = "Color", type = "color" },
                { key = "Brightness", label = "Brightness", type = "graph" },
                { key = "Transparency", label = "Transparency", type = "graph" },
                { key = "Scale", label = "Scale", type = "graph" }
            }
        },
        {
            name = "Advanced",
            collapsed = true,
            rows = {
                { key = "Keyframes", label = "Anim. Steps", type = "input", default = "100" },
                {
                    key = "EmitParent",
                    label = "Emit Into",
                    type = "path",
                    config = { kind = "instance-picker", objectValue = "EmitParent", acceptAnyInstance = true }
                },
                { key = "PreloadTexture", label = "Preload Texture", type = "toggle" },
                { key = "Pool", label = "Pool", type = "toggle" }
            }
        }
    }
    refs.RocksSection, refs.Rocks = W.buildTypeSection(scroll, "Rocks", rkDefs, 3)
    refs.RocksSection.Visible = false
    appendEventsTo(refs.Rocks, refs.RocksSection, "Rocks")
end

return BuildPropertiesRocks
