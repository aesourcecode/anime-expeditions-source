--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- BuildPropertiesLightning - Properties panel section for Lightning, built by
-- BuildProperties.

local W = require(script.Parent.Widgets)
local WidgetEvents = require(script.Parent.WidgetEvents)
local BuildPropertiesLightning = {}

local function appendEventsTo(typeRefs, section, typeName)
    if not section then
        return
    end
    local body = section:FindFirstChild("Body") or section
    typeRefs.Events = WidgetEvents.buildEventsSection(body, typeName, 100)
end

function BuildPropertiesLightning.buildSection(scroll, refs)
    local lnDefs = {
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
                { key = "Rate", label = "Rate", type = "input", default = "10" },
                { key = "Lifetime", label = "Lifetime", type = "input", default = "1, 1", placeholder = "min, max" },
                { key = "Linger", label = "Linger", type = "input", default = "0" },
                { key = "Timescale", label = "Timescale", type = "graph" }
            }
        },
        -- TargetMode gates the target / seek / directional rows (PropertyInputsLightning,
        -- PopulateLightning). Shape rows are "min, max" ranges rolled per bolt.
        {
            name = "Bolt",
            rows = {
                {
                    key = "TargetMode",
                    label = "Target Mode",
                    type = "dropdown",
                    options = { "Directional", "Point", "Seek" },
                    default = "Directional"
                },
                {
                    key = "Target",
                    label = "Target",
                    type = "path",
                    config = { kind = "instance-picker", objectValue = "Target" }
                },
                {
                    key = "SeekRadius",
                    label = "Seek Radius",
                    type = "input",
                    default = "30, 30",
                    placeholder = "min, max studs"
                },
                { key = "SeekRetarget", label = "Retarget", type = "toggle" },
                {
                    key = "SeekBias",
                    label = "Seek Bias",
                    type = "input",
                    default = "0",
                    placeholder = "0=random, 1=nearest"
                },
                {
                    key = "RetargetSpeed",
                    label = "Retarget Speed",
                    type = "input",
                    default = "0",
                    placeholder = "studs/s, 0=instant"
                },
                {
                    key = "Direction",
                    label = "Direction",
                    type = "dropdown",
                    options = { "Top", "Bottom", "Front", "Back", "Left", "Right" },
                    default = "Top"
                },
                { key = "SpreadAngle", label = "SpreadAngle", type = "input", default = "0, 0", placeholder = "x, y" },
                { key = "Length", label = "Length", type = "input", default = "20, 20", placeholder = "min, max" },
                {
                    key = "GrowthSpeed",
                    label = "Growth Speed",
                    type = "input",
                    default = "0, 0",
                    placeholder = "min, max studs/s (0=instant, negative=reverse)"
                },
                {
                    key = "ShapeMode",
                    label = "Shape Mode",
                    type = "dropdown",
                    options = { "Jitter", "Scroll", "JitterScroll" },
                    default = "Jitter"
                },
                {
                    key = "SegmentCount",
                    label = "Segments",
                    type = "input",
                    default = "12, 12",
                    placeholder = "min, max"
                },
                {
                    key = "Amplitude",
                    label = "Amplitude",
                    type = "input",
                    default = "0.15, 0.15",
                    placeholder = "min, max (of length)"
                },
                {
                    key = "AmplitudeDecay",
                    label = "Amp. Decay",
                    type = "input",
                    default = "0.5, 0.5",
                    placeholder = "min, max (0-1)"
                },
                {
                    key = "JitterRate",
                    label = "Jitter Rate",
                    type = "input",
                    default = "15, 15",
                    placeholder = "min, max Hz, 0=static"
                },
                {
                    key = "ScrollSpeed",
                    label = "Scroll Speed",
                    type = "input",
                    default = "1, 1",
                    placeholder = "min, max waves/s"
                },
                {
                    key = "Waves",
                    label = "Waves",
                    type = "input",
                    default = "3, 3",
                    placeholder = "min, max cycles"
                },
                {
                    key = "Sag",
                    label = "Sag",
                    type = "input",
                    default = "0, 0",
                    placeholder = "min, max (of length)"
                },
                {
                    key = "SagShape",
                    label = "Sag Shape",
                    type = "input",
                    default = "1, 1",
                    placeholder = "min, max (1=parabola, 0.5=circle)"
                },
                {
                    key = "ForkChance",
                    label = "Fork Chance",
                    type = "input",
                    default = "0, 0",
                    placeholder = "min, max (0-1)"
                },
                {
                    key = "ForkDepth",
                    label = "Fork Depth",
                    type = "input",
                    default = "0, 0",
                    placeholder = "min, max (0-2)"
                },
                {
                    key = "ForkLengthScale",
                    label = "Fork Length",
                    type = "input",
                    default = "0.4, 0.4",
                    placeholder = "min, max (fraction)"
                }
            }
        },
        -- Origin offsets, rotation and spawn shape, as a Part emitter's.
        {
            name = "Spawn",
            collapsed = true,
            rows = {
                {
                    key = "DirMode",
                    label = "Dir. Mode",
                    type = "dropdown",
                    options = { "RigidLocal", "Local", "Global" },
                    default = "RigidLocal"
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
                    placeholder = "min, max",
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
                    key = "UseShape",
                    label = "Use shape",
                    type = "toggle_group",
                    children = {
                        {
                            key = "Shape",
                            label = "Shape",
                            type = "dropdown",
                            options = { "Box", "Sphere", "Cylinder", "Disc" },
                            default = "Box"
                        },
                        {
                            key = "ShapeDirection",
                            label = "Bolt Direction",
                            type = "dropdown",
                            options = { "Emitter", "Radial" },
                            default = "Emitter"
                        },
                        {
                            key = "ShapeInOut",
                            label = "Radial Dir",
                            type = "dropdown",
                            options = { "Outward", "Inward", "InAndOut" },
                            default = "Outward"
                        },
                        {
                            key = "ShapePartial",
                            label = "Hollow",
                            type = "input",
                            default = "0",
                            placeholder = "0=solid, 1=hollow"
                        },
                        {
                            key = "ShapePart",
                            label = "Shape Part",
                            type = "path",
                            config = { kind = "instance-picker", objectValue = "ShapePart", validate = "BasePart" }
                        }
                    }
                }
            }
        },
        -- Speed moves the origin along the launch direction; PosOffset graphs displace it
        -- over life.
        {
            name = "Motion",
            collapsed = true,
            rows = {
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
                { key = "Gradient", label = "Gradient", type = "color" },
                { key = "Brightness", label = "Brightness", type = "graph" },
                { key = "Transparency", label = "Transparency", type = "graph" },
                { key = "Thickness", label = "Thickness", type = "graph" },
                { key = "ThicknessProfile", label = "Taper", type = "graph" }
            }
        },
        -- A flat disk at the strike point, normal to the surface, tinted by the bolt tip.
        -- Manual mode shows the transparency / brightness graphs (PopulateLightning).
        {
            name = "Impact",
            collapsed = true,
            rows = {
                {
                    key = "DiskEnabled",
                    label = "Impact Disk",
                    type = "toggle_group",
                    children = {
                        {
                            key = "DiskMode",
                            label = "Disk Mode",
                            type = "dropdown",
                            options = { "Follow", "Manual" },
                            default = "Follow"
                        },
                        { key = "DiskSize", label = "Disk Size", type = "graph" },
                        { key = "DiskTransparency", label = "Disk Transp.", type = "graph" },
                        { key = "DiskBrightness", label = "Disk Bright.", type = "graph" },
                        {
                            key = "DiskTexture",
                            label = "Disk Texture",
                            type = "input",
                            default = "",
                            placeholder = "rbxassetid://... or none"
                        },
                        {
                            key = "DiskOffset",
                            label = "Disk Offset",
                            type = "input",
                            default = "0.05",
                            placeholder = "studs off the surface"
                        }
                    }
                }
            }
        },
        -- The bolt's start rides the linked object. No WeldWithoutRotation: a start has
        -- no offset to rotate, so it would act as Follow.
        {
            name = "Link",
            collapsed = true,
            rows = {
                {
                    key = "Link",
                    label = "Link Dir.",
                    type = "path",
                    config = {
                        kind = "instance-picker",
                        objectValue = "Link",
                        setAttributes = { LinkSource = "Object" },
                        clearAttributes = { LinkSource = "None" }
                    }
                },
                {
                    key = "LinkSource",
                    label = "Link",
                    type = "dropdown",
                    options = { "None", "Camera", "Object" },
                    default = "None"
                },
                {
                    key = "LinkMode",
                    label = "Link Mode",
                    type = "dropdown",
                    options = { "Weld", "Follow", "Pivot", "RigidLocal" },
                    default = "Follow"
                },
                {
                    key = "LinkAxes",
                    label = "Link Axes",
                    type = "link_axes",
                    groups = {
                        { prefix = "Pos", attrs = { X = "LinkPosX", Y = "LinkPosY", Z = "LinkPosZ" } },
                        { prefix = "Rot", attrs = { X = "LinkRotX", Y = "LinkRotY", Z = "LinkRotZ" } }
                    }
                }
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
    refs.LightningSection, refs.Lightning = W.buildTypeSection(scroll, "Lightnings", lnDefs, 3)
    refs.LightningSection.Visible = false
    appendEventsTo(refs.Lightning, refs.LightningSection, "Lightning")
end

return BuildPropertiesLightning
