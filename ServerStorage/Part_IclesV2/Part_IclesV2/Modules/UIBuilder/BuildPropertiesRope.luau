--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- BuildPropertiesRope - Properties panel section for Rope, built by BuildProperties.

local W = require(script.Parent.Widgets)
local WidgetEvents = require(script.Parent.WidgetEvents)
local BuildPropertiesRope = {}

local function appendEventsTo(typeRefs, section, typeName)
    if not section then
        return
    end
    local body = section:FindFirstChild("Body") or section
    typeRefs.Events = WidgetEvents.buildEventsSection(body, typeName, 100)
end

function BuildPropertiesRope.buildSection(scroll, refs)
    local rpDefs = {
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
                { key = "Rate", label = "Rate", type = "input", default = "1" },
                { key = "Lifetime", label = "Lifetime", type = "input", default = "2, 2", placeholder = "min, max" },
                {
                    key = "GrowIn",
                    label = "Grow In",
                    type = "input",
                    default = "0",
                    placeholder = "pay-out window (0-0.9 of life)"
                },
                {
                    key = "DeathMode",
                    label = "Death Mode",
                    type = "dropdown",
                    options = { "None", "Retract", "Release" },
                    default = "None"
                },
                {
                    key = "DeathWindow",
                    label = "Death Window",
                    type = "input",
                    default = "0.2",
                    placeholder = "fraction of life"
                },
                { key = "Linger", label = "Linger", type = "input", default = "0" },
                { key = "Timescale", label = "Timescale", type = "graph" }
            }
        },
        {
            name = "Spawn",
            rows = {
                {
                    key = "PinMode",
                    label = "Pin Mode",
                    type = "dropdown",
                    options = { "BothEnds", "StartOnly", "Launch" },
                    default = "BothEnds"
                },
                {
                    key = "Target",
                    label = "End Anchor",
                    type = "path",
                    config = { kind = "instance-picker", objectValue = "Target" }
                },
                {
                    key = "SpawnTarget",
                    label = "Spawn Target",
                    type = "dropdown",
                    options = { "Start", "End" },
                    default = "Start"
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
                },
                {
                    key = "PositionEvenCycle",
                    label = "Pos. Cycle",
                    type = "input",
                    default = "0, 0",
                    placeholder = "min, max"
                },
                {
                    key = "RotOrder",
                    label = "Rot Order",
                    type = "dropdown",
                    options = { "Global", "LocalXYZ", "LocalXZY", "LocalYXZ", "LocalYZX", "LocalZXY", "LocalZYX" },
                    default = "Global"
                },
                {
                    key = "Rot",
                    label = "Rotation",
                    type = "axis_input",
                    axes = { "X", "Y", "Z" },
                    placeholder = "min, max deg",
                    config = {
                        kind = "axis-link",
                        axes = { "RotX", "RotY", "RotZ" },
                        evenAttrs = { X = "RotXEven", Y = "RotYEven", Z = "RotZEven" }
                    }
                },
                {
                    key = "RotationEvenCycle",
                    label = "Rot. Cycle",
                    type = "input",
                    default = "0, 0",
                    placeholder = "min, max"
                }
            }
        },
        {
            name = "Rope",
            rows = {
                {
                    key = "SegmentCount",
                    label = "Segments",
                    type = "input",
                    default = "12, 12",
                    placeholder = "min, max"
                },
                {
                    key = "RopeLength",
                    label = "Rope Length",
                    type = "input",
                    default = "0, 0",
                    placeholder = "min, max studs (0 = auto; set for Launch)"
                },
                {
                    key = "Slack",
                    label = "Slack",
                    type = "input",
                    default = "1.2",
                    placeholder = "auto-length multiplier"
                },
                {
                    key = "Stiffness",
                    label = "Stiffness",
                    type = "input",
                    default = "4",
                    placeholder = "1-10 iterations"
                },
                {
                    key = "BendStiffness",
                    label = "Bend Stiffness",
                    type = "input",
                    default = "0",
                    placeholder = "0 floppy - 1 rigid"
                },
                { key = "Damping", label = "Damping", type = "input", default = "0.03", placeholder = "0-0.5" },
                { key = "Gravity", label = "Gravity", type = "input", default = "0, -40, 0", placeholder = "x, y, z" },
                {
                    key = "WindAmplitude",
                    label = "Wind",
                    type = "input",
                    default = "0, 0",
                    placeholder = "min, max studs/s²"
                },
                {
                    key = "WindFrequency",
                    label = "Wind Freq.",
                    type = "input",
                    default = "2",
                    placeholder = "wave speed"
                }
            }
        },
        {
            name = "Motion",
            collapsed = true,
            rows = {
                {
                    key = "MotionTarget",
                    label = "Motion Target",
                    type = "dropdown",
                    options = { "Start", "End" },
                    default = "Start"
                },
                {
                    key = "Direction",
                    label = "Direction",
                    type = "dropdown",
                    options = { "Top", "Bottom", "Front", "Back", "Left", "Right" },
                    default = "Front"
                },
                {
                    key = "SpreadAngle",
                    label = "SpreadAngle",
                    type = "input",
                    default = "0, 0",
                    placeholder = "x, y degrees"
                },
                {
                    key = "MotionDirection",
                    label = "Motion Direction",
                    type = "dropdown",
                    options = { "Top", "Bottom", "Front", "Back", "Left", "Right" },
                    default = "Front"
                },
                {
                    key = "LaunchSpeed",
                    label = "Launch Speed",
                    type = "input",
                    default = "40, 40",
                    placeholder = "min, max studs/s"
                },
                { key = "Speed", label = "Speed", type = "graph" },
                {
                    key = "Acceleration",
                    label = "Acceleration",
                    type = "input",
                    default = "0, 0, 0",
                    placeholder = "x, y, z"
                },
                { key = "Drag", label = "Drag", type = "input", default = "0" },
                {
                    key = "DisplacementMode",
                    label = "Displacement Mode",
                    type = "dropdown",
                    options = { "Global", "Local", "RigidLocal" },
                    default = "Global"
                },
                {
                    key = "PosOffset",
                    label = "Displacement",
                    type = "axis_graph_select",
                    axes = { "X", "Y", "Z" },
                    config = { kind = "axis-link", axes = { "PosOffsetX", "PosOffsetY", "PosOffsetZ" } }
                },
                { key = "Turbulence", label = "Turbulence", type = "graph" },
                { key = "TurbulenceFrequency", label = "Turb. Frequency", type = "input", default = "1" }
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
                { key = "Thickness", label = "Thickness", type = "graph" },
                { key = "ThicknessProfile", label = "Taper", type = "graph" }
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
    refs.RopeSection, refs.Rope = W.buildTypeSection(scroll, "Ropes", rpDefs, 3)
    refs.RopeSection.Visible = false
    appendEventsTo(refs.Rope, refs.RopeSection, "Rope")
end

return BuildPropertiesRope
