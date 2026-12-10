--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Row-definition tables for the Properties panel's type sections. A constructor, so each
-- buildProperties() call gets fresh tables (built through W.buildTypeSection). Sections
-- show in PropertyCatalog.SECTION_RANK order: Emission > Appearance (Blender under it) >
-- Spawn > Motion > the rest in array order > Events > Advanced. A toggle_group's children
-- come after the section's other rows.

local reactorRows = require(script.Parent.BuildPropertiesReactorRows)

return function()
    local partDefs = {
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
                { key = "Linger", label = "Linger", type = "input", default = "0", placeholder = "seconds" },
                { key = "Timescale", label = "Timescale", type = "graph" }
            }
        },
        {
            name = "Spawn",
            collapsed = true,
            rows = {
                {
                    key = "Orientation",
                    label = "Orientation",
                    type = "dropdown",
                    options = {
                        "None",
                        "FacingCamera",
                        "FacingCameraWorldUp",
                        "VelocityParallel",
                        "VelocityPerpendicular"
                    },
                    default = "None"
                },
                {
                    key = "PosMode",
                    label = "Pos. Mode",
                    type = "dropdown",
                    options = { "Local", "Global", "RigidLocal" },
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
                            key = "ShapeInOut",
                            label = "Direction",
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
                        { key = "LookAtInitially", label = "Look at initially", type = "toggle" },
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
                { key = "SpreadAngle", label = "SpreadAngle", type = "input", default = "0, 0", placeholder = "x, y" },
                {
                    key = "DirMode",
                    label = "Dir. Mode",
                    type = "dropdown",
                    options = { "RigidLocal", "Local", "Global" },
                    default = "RigidLocal"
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
                { key = "InvertMotion", label = "Reverse Motion", type = "toggle" },
                {
                    key = "DisplacementMode",
                    label = "Displacement Mode",
                    type = "dropdown",
                    options = { "Global", "Local", "RigidLocal", "Rotating" },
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
                { key = "TurbulenceFrequency", label = "Turb. Frequency", type = "input", default = "1" },
                {
                    key = "RotMode",
                    label = "Rotation Mode",
                    type = "dropdown",
                    options = { "OverLife", "Speed" },
                    default = "OverLife"
                },
                {
                    key = "RotSpeed",
                    label = "Rotation Speed",
                    type = "axis_graph_select",
                    axes = { "X", "Y", "Z" },
                    config = { kind = "axis-link", axes = { "RotSpeedX", "RotSpeedY", "RotSpeedZ" } }
                },
                {
                    key = "AccelerationTowardsInstance",
                    label = "Accel toward",
                    type = "toggle_group",
                    children = {
                        {
                            key = "AccelTarget",
                            label = "Target",
                            type = "path",
                            config = { kind = "instance-picker", objectValue = "AccelTarget" }
                        },
                        { key = "AccelStrength", label = "Strength", type = "graph" }
                    }
                }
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
                {
                    key = "Size",
                    label = "Size",
                    type = "axis_graph_select",
                    axes = { "X", "Y", "Z" },
                    config = { kind = "axis-link", axes = { "SizeX", "SizeY", "SizeZ" } }
                },
                { key = "ZOffset", label = "Z-Offset", type = "input", default = "0" }
            }
        },
        {
            name = "Flipbook",
            collapsed = true,
            rows = {
                {
                    key = "FlipMode",
                    label = "Mode",
                    type = "dropdown",
                    options = { "None", "OneShot", "Loop", "PingPong" },
                    default = "OneShot"
                },
                {
                    key = "FlipFramerate",
                    label = "Framerate",
                    type = "input",
                    default = "30, 30",
                    placeholder = "min, max"
                },
                { key = "FlipStartRandom", label = "StartRandom", type = "toggle" },
                { key = "FlipReverse", label = "Reverse", type = "toggle" }
            }
        },
        {
            name = "Mesh Frames",
            collapsed = true,
            rows = {
                {
                    key = "MeshFrameMode",
                    label = "Mode",
                    type = "dropdown",
                    options = { "None", "OneShot", "Loop", "PingPong" },
                    default = "OneShot"
                },
                {
                    key = "MeshFrameFramerate",
                    label = "Framerate",
                    type = "input",
                    default = "24, 24",
                    placeholder = "min, max"
                },
                { key = "MeshFrameStartRandom", label = "Start Random", type = "toggle" },
                { key = "MeshFrameReverse", label = "Reverse", type = "toggle" }
            }
        },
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
                    options = { "Weld", "Follow", "Pivot", "WeldWithoutRotation", "RigidLocal" },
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
        -- A mesh part-icle that becomes a Reactor: the switch and the Reactor's own rows.
        reactorRows.forPartIcle(),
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

    local beamDefs = {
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
                { key = "Timescale", label = "Timescale", type = "graph" }
            }
        },
        {
            name = "Shape",
            rows = {
                {
                    key = "Attachment0",
                    label = "Attachment 0",
                    type = "path",
                    config = {
                        kind = "instance-picker",
                        renderTemplateProperty = "Attachment0",
                        validate = "Attachment"
                    }
                },
                {
                    key = "Attachment1",
                    label = "Attachment 1",
                    type = "path",
                    config = {
                        kind = "instance-picker",
                        renderTemplateProperty = "Attachment1",
                        validate = "Attachment"
                    }
                },
                { key = "Width0", label = "Width0", type = "graph" },
                { key = "Width1", label = "Width1", type = "graph" },
                { key = "CurveSize0", label = "CurveSize0", type = "graph" },
                { key = "CurveSize1", label = "CurveSize1", type = "graph" },
                { key = "Segments", label = "Segments", type = "graph" },
                { key = "FaceCamera", label = "FaceCamera", type = "toggle" }
            }
        },
        {
            name = "Appearance",
            rows = {
                { key = "Brightness", label = "Brightness", type = "graph" },
                { key = "LightEmission", label = "Light Emission", type = "graph" },
                { key = "LightInfluence", label = "Light Influence", type = "graph" },
                { key = "ZOffset", label = "ZOffset", type = "input", default = "0" }
            }
        },
        {
            name = "Texture",
            rows = {
                {
                    key = "Texture",
                    label = "Texture",
                    type = "input",
                    default = "",
                    placeholder = "rbxassetid:// or ID"
                },
                { key = "TextureLength", label = "Tex. Length", type = "graph" },
                { key = "TextureSpeed", label = "Tex. Speed", type = "graph" },
                {
                    key = "TextureMode",
                    label = "Tex. Mode",
                    type = "dropdown",
                    options = { "Stretch", "Wrap", "Static" },
                    default = "Stretch"
                }
            }
        },
        {
            name = "Flipbook",
            collapsed = true,
            rows = {
                {
                    key = "FlipMode",
                    label = "Mode",
                    type = "dropdown",
                    options = { "None", "OneShot", "Loop", "PingPong" },
                    default = "OneShot"
                },
                {
                    key = "FlipFramerate",
                    label = "Framerate",
                    type = "input",
                    default = "30, 30",
                    placeholder = "min, max"
                },
                { key = "FlipStartRandom", label = "StartRandom", type = "toggle" },
                { key = "FlipReverse", label = "Reverse", type = "toggle" }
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

    local plDefs = {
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
                { key = "Rate", label = "Rate", type = "input", default = "10" },
                { key = "Lifetime", label = "Lifetime", type = "input", default = "1, 1", placeholder = "min, max" },
                { key = "Linger", label = "Linger", type = "input", default = "0" },
                { key = "Timescale", label = "Timescale", type = "graph" }
            }
        },
        {
            name = "Light",
            rows = {
                { key = "Range", label = "Range", type = "graph" },
                { key = "Brightness", label = "Brightness", type = "graph" },
                { key = "Color", label = "Color", type = "color" },
                { key = "Angle", label = "Angle", type = "graph" },
                {
                    key = "Face",
                    label = "Face",
                    type = "dropdown",
                    options = { "Front", "Back", "Top", "Bottom", "Left", "Right" }
                },
                { key = "Shadows", label = "Shadows", type = "toggle" }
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
                { key = "Pool", label = "Pool", type = "toggle" }
            }
        }
    }

    local hlDefs = {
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
                {
                    key = "Adornee",
                    label = "Adornee",
                    type = "path",
                    config = { kind = "instance-picker", objectValue = "Adornee", acceptAnyInstance = true }
                },
                { key = "Linger", label = "Linger", type = "input", default = "0" },
                { key = "Timescale", label = "Timescale", type = "graph" }
            }
        },
        {
            name = "Appearance",
            rows = {
                { key = "FillColor", label = "Fill Color", type = "color" },
                { key = "FillTransparency", label = "Fill Transparency", type = "graph" },
                { key = "OutlineColor", label = "Outline Color", type = "color" },
                { key = "OutlineTransparency", label = "Outline Transparency", type = "graph" },
                { key = "DepthMode", label = "Depth Mode", type = "dropdown", options = { "AlwaysOnTop", "Occluded" } }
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
                { key = "Pool", label = "Pool", type = "toggle" }
            }
        }
    }

    local trailDefs = {
        {
            name = "Emission",
            rows = {
                { key = "Enabled", label = "Enabled", type = "toggle" },
                -- No Duration row: the Duration box at the top of the panel edits the
                -- same EmitDuration. Readers guard on
                -- `TR.Duration and TR.Duration.input`.
                { key = "Lifetime", label = "Lifetime", type = "input", default = "2" }
            }
        },
        {
            name = "Shape",
            rows = {
                {
                    key = "Attachment0",
                    label = "Attachment 0",
                    type = "path",
                    config = { kind = "instance-picker", directProperty = "Attachment0", validate = "Attachment" }
                },
                {
                    key = "Attachment1",
                    label = "Attachment 1",
                    type = "path",
                    config = { kind = "instance-picker", directProperty = "Attachment1", validate = "Attachment" }
                },
                { key = "MinLength", label = "MinLength", type = "input", default = "0.1" },
                { key = "MaxLength", label = "MaxLength", type = "input", default = "0" },
                { key = "FaceCamera", label = "FaceCamera", type = "toggle" }
            }
        },
        {
            name = "Appearance",
            rows = {
                { key = "Color", label = "Color", type = "color" },
                { key = "Brightness", label = "Brightness", type = "input", default = "1" },
                { key = "Transparency", label = "Transparency", type = "graph" },
                { key = "WidthScale", label = "WidthScale", type = "graph" },
                { key = "LightEmission", label = "Light Emission", type = "input", default = "0" },
                { key = "LightInfluence", label = "Light Influence", type = "input", default = "1" }
            }
        },
        {
            name = "Texture",
            rows = {
                {
                    key = "Texture",
                    label = "Texture",
                    type = "input",
                    default = "",
                    placeholder = "rbxassetid:// or ID"
                },
                { key = "TextureLength", label = "Tex. Length", type = "input", default = "1" },
                {
                    key = "TextureMode",
                    label = "Tex. Mode",
                    type = "dropdown",
                    options = { "Stretch", "Wrap", "Static" },
                    default = "Stretch"
                }
            }
        },
        {
            name = "Advanced",
            collapsed = true,
            rows = {
                { key = "PreloadTexture", label = "Preload Texture", type = "toggle" }
            }
        }
    }

    local teDefs = {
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
                { key = "Lifetime", label = "Lifetime", type = "input", default = "2, 2", placeholder = "min, max" },
                { key = "TrailLife", label = "Trail Life", type = "input", default = "2, 2", placeholder = "min, max" },
                { key = "Linger", label = "Linger", type = "input", default = "0" },
                { key = "Timescale", label = "Timescale", type = "graph" }
            }
        },
        {
            name = "Shape",
            rows = {
                { key = "MinLength", label = "MinLength", type = "graph" },
                { key = "MaxLength", label = "MaxLength", type = "graph" },
                { key = "FaceCamera", label = "FaceCamera", type = "toggle" }
            }
        },
        {
            name = "Appearance",
            rows = {
                { key = "Brightness", label = "Brightness", type = "graph" },
                { key = "LightEmission", label = "Light Emission", type = "graph" },
                { key = "LightInfluence", label = "Light Influence", type = "graph" }
            }
        },
        {
            name = "Texture",
            rows = {
                {
                    key = "Texture",
                    label = "Texture",
                    type = "input",
                    default = "",
                    placeholder = "rbxassetid:// or ID"
                },
                { key = "TextureLength", label = "Tex. Length", type = "graph" },
                {
                    key = "TextureMode",
                    label = "Tex. Mode",
                    type = "dropdown",
                    options = { "Stretch", "Wrap", "Static" },
                    default = "Stretch"
                }
            }
        },
        {
            name = "Flipbook",
            collapsed = true,
            rows = {
                {
                    key = "TrailFlipbookMode",
                    label = "Mode",
                    type = "dropdown",
                    options = { "None", "OneShot", "Loop", "PingPong" },
                    default = "OneShot"
                },
                {
                    key = "TrailFlipbookFramerate",
                    label = "Framerate",
                    type = "input",
                    default = "30, 30",
                    placeholder = "min, max"
                },
                { key = "TrailFlipbookStartRandom", label = "Start Random", type = "toggle" },
                { key = "TrailFlipbookReverse", label = "Reverse", type = "toggle" }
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
                { key = "Pool", label = "Pool", type = "toggle" }
            }
        }
    }

    local attachDefs = {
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
        {
            name = "Spawn",
            collapsed = true,
            rows = {
                {
                    key = "Orientation",
                    label = "Orientation",
                    type = "dropdown",
                    options = {
                        "None",
                        "FacingCamera",
                        "FacingCameraWorldUp",
                        "VelocityParallel",
                        "VelocityPerpendicular"
                    },
                    default = "None"
                },
                {
                    key = "PosMode",
                    label = "Pos. Mode",
                    type = "dropdown",
                    options = { "Local", "Global", "RigidLocal" },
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
                { key = "ZOffset", label = "Z-Offset", type = "input", default = "0" }
            }
        },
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
                { key = "SpreadAngle", label = "SpreadAngle", type = "input", default = "0, 0", placeholder = "x, y" },
                {
                    key = "DirMode",
                    label = "Dir. Mode",
                    type = "dropdown",
                    options = { "RigidLocal", "Local", "Global" },
                    default = "RigidLocal"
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
                { key = "InvertMotion", label = "Reverse Motion", type = "toggle" },
                {
                    key = "DisplacementMode",
                    label = "Displacement Mode",
                    type = "dropdown",
                    options = { "Global", "Local", "RigidLocal", "Rotating" },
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
                { key = "TurbulenceFrequency", label = "Turb. Frequency", type = "input", default = "1" },
                {
                    key = "RotMode",
                    label = "Rotation Mode",
                    type = "dropdown",
                    options = { "OverLife", "Speed" },
                    default = "OverLife"
                },
                {
                    key = "RotSpeed",
                    label = "Rotation Speed",
                    type = "axis_graph_select",
                    axes = { "X", "Y", "Z" },
                    config = { kind = "axis-link", axes = { "RotSpeedX", "RotSpeedY", "RotSpeedZ" } }
                }
            }
        },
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
                    options = { "Weld", "Follow", "Pivot", "WeldWithoutRotation", "RigidLocal" },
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
                { key = "Pool", label = "Pool", type = "toggle" }
            }
        }
    }

    local modelDefs = {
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
        {
            name = "Spawn",
            collapsed = true,
            rows = {
                {
                    key = "Orientation",
                    label = "Orientation",
                    type = "dropdown",
                    options = {
                        "None",
                        "FacingCamera",
                        "FacingCameraWorldUp",
                        "VelocityParallel",
                        "VelocityPerpendicular"
                    },
                    default = "None"
                },
                {
                    key = "PosMode",
                    label = "Pos. Mode",
                    type = "dropdown",
                    options = { "Local", "Global", "RigidLocal" },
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
                { key = "ZOffset", label = "Z-Offset", type = "input", default = "0" }
            }
        },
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
                { key = "SpreadAngle", label = "SpreadAngle", type = "input", default = "0, 0", placeholder = "x, y" },
                {
                    key = "DirMode",
                    label = "Dir. Mode",
                    type = "dropdown",
                    options = { "RigidLocal", "Local", "Global" },
                    default = "RigidLocal"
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
                { key = "InvertMotion", label = "Reverse Motion", type = "toggle" },
                {
                    key = "DisplacementMode",
                    label = "Displacement Mode",
                    type = "dropdown",
                    options = { "Global", "Local", "RigidLocal", "Rotating" },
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
                { key = "TurbulenceFrequency", label = "Turb. Frequency", type = "input", default = "1" },
                {
                    key = "RotMode",
                    label = "Rotation Mode",
                    type = "dropdown",
                    options = { "OverLife", "Speed" },
                    default = "OverLife"
                },
                {
                    key = "RotSpeed",
                    label = "Rotation Speed",
                    type = "axis_graph_select",
                    axes = { "X", "Y", "Z" },
                    config = { kind = "axis-link", axes = { "RotSpeedX", "RotSpeedY", "RotSpeedZ" } }
                }
            }
        },
        {
            name = "Scale",
            rows = {
                { key = "Scale", label = "Scale", type = "graph" },
                { key = "ScaleTextureLength", label = "Scale Texture", type = "toggle" },
                { key = "ScaleMotion", label = "Scale Motion", type = "toggle" },
                { key = "ScaleRotation", label = "Scale Rotation", type = "toggle" }
            }
        },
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
                    options = { "Weld", "Follow", "Pivot", "WeldWithoutRotation", "RigidLocal" },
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

    local peDefs = {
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
                { key = "Rate", label = "Rate", type = "input", default = "10" },
                { key = "Lifetime", label = "Lifetime", type = "input", default = "1, 1", placeholder = "min, max" },
                { key = "TimeScale", label = "Time Scale", type = "input", default = "1" }
            }
        },
        {
            name = "Shape",
            collapsed = true,
            rows = {
                {
                    key = "Shape",
                    label = "Shape",
                    type = "dropdown",
                    options = { "Box", "Sphere", "Cylinder", "Disc" },
                    default = "Box"
                },
                {
                    key = "ShapeStyle",
                    label = "Style",
                    type = "dropdown",
                    options = { "Volume", "Surface" },
                    default = "Volume"
                },
                {
                    key = "ShapeInOut",
                    label = "InOut",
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
                }
            }
        },
        {
            name = "Motion",
            rows = {
                {
                    key = "EmissionDirection",
                    label = "Direction",
                    type = "dropdown",
                    options = { "Top", "Bottom", "Front", "Back", "Left", "Right" },
                    default = "Top"
                },
                { key = "SpreadAngle", label = "SpreadAngle", type = "input", default = "0, 0", placeholder = "x, y" },
                { key = "Speed", label = "Speed", type = "input", default = "0, 0", placeholder = "min, max" },
                {
                    key = "Acceleration",
                    label = "Acceleration",
                    type = "input",
                    default = "0, 0, 0",
                    placeholder = "x, y, z"
                },
                { key = "Drag", label = "Drag", type = "input", default = "0" },
                {
                    key = "RotSpeed",
                    label = "Rotation Speed",
                    type = "input",
                    default = "0, 0",
                    placeholder = "min, max"
                },
                {
                    key = "VelocityInheritance",
                    label = "Vel. Inherit",
                    type = "input",
                    default = "0",
                    placeholder = "0-1"
                },
                { key = "WindAffectsDrag", label = "Wind Drag", type = "toggle" }
            }
        },
        {
            name = "Appearance",
            rows = {
                {
                    key = "Texture",
                    label = "Texture",
                    type = "input",
                    default = "",
                    placeholder = "rbxassetid:// or ID"
                },
                { key = "Color", label = "Color", type = "color" },
                { key = "Brightness", label = "Brightness", type = "input", default = "1" },
                { key = "Size", label = "Size", type = "graph" },
                { key = "Transparency", label = "Transparency", type = "graph" },
                { key = "Squash", label = "Squash", type = "graph" },
                -- How a particle's image is turned and faced: part of its look, not of
                -- where it spawns.
                { key = "Rotation", label = "Rotation", type = "input", default = "0, 0", placeholder = "min, max" },
                {
                    key = "Orientation",
                    label = "Orientation",
                    type = "dropdown",
                    options = { "FacingCamera", "FacingCameraWorldUp", "VelocityParallel", "VelocityPerpendicular" },
                    default = "FacingCamera"
                },
                -- Shown for VelocityPerpendicular only (PopulateExtra): the image turns
                -- with the emitter's parent instead of world up, and Spread only tilts
                -- it.
                { key = "LockRoll", label = "Lock Roll", type = "toggle" },
                -- Shown with Lock Roll on: each burst also spins with the part-icle copy
                -- it sits on.
                { key = "FollowSpin", label = "Follow Spin", type = "toggle" },
                { key = "LockedToPart", label = "LockedToPart", type = "toggle" },
                { key = "ZOffset", label = "ZOffset", type = "input", default = "0" },
                { key = "LightEmission", label = "Light Emission", type = "input", default = "0", placeholder = "0-1" },
                {
                    key = "LightInfluence",
                    label = "Light Influence",
                    type = "input",
                    default = "1",
                    placeholder = "0-1"
                }
            }
        },
        {
            name = "Flipbook",
            collapsed = true,
            rows = {
                -- "cols, rows" maps to FlipbookLayout: Grid2x2/4x4/8x8 for matching
                -- squares, else Custom + FlipbookSizeX/Y. "0, 0" is no flipbook.
                { key = "FlipbookGrid", label = "Grid", type = "input", default = "0, 0", placeholder = "cols, rows" },
                -- The options are Enum.ParticleFlipbookMode names: the dropdown and
                -- Populate look them up by name.
                {
                    key = "FlipbookMode",
                    label = "Mode",
                    type = "dropdown",
                    options = { "Loop", "OneShot", "PingPong", "Random" },
                    default = "Loop"
                },
                {
                    key = "FlipbookFramerate",
                    label = "Framerate",
                    type = "input",
                    default = "30, 30",
                    placeholder = "min, max"
                },
                { key = "FlipbookStartRandom", label = "StartRandom", type = "toggle" },
                { key = "FlipbookBlendFrames", label = "Blend Frames", type = "toggle" }
            }
        },
        {
            name = "Advanced",
            collapsed = true,
            rows = {
                { key = "PreloadTexture", label = "Preload Texture", type = "toggle" }
            }
        }
    }

    return {
        partDefs = partDefs,
        beamDefs = beamDefs,
        plDefs = plDefs,
        hlDefs = hlDefs,
        trailDefs = trailDefs,
        teDefs = teDefs,
        attachDefs = attachDefs,
        modelDefs = modelDefs,
        peDefs = peDefs
    }
end
