--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- BuildPropertiesMatte - Properties panel section for Matte, built by BuildProperties.

local W = require(script.Parent.Widgets)
local BuildPropertiesMatte = {}

function BuildPropertiesMatte.buildSection(scroll, refs)
    local matteDefs = {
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
                { key = "Rate", label = "Rate", type = "input", default = "1" },
                { key = "Lifetime", label = "Lifetime", type = "input", default = "2, 2", placeholder = "min, max" }
            }
        },
        -- Active marks what an Inventory insert fills, as a decal layer's Active pill
        -- does.
        {
            name = "Look",
            rows = {
                {
                    key = "PictureActive",
                    label = "Inventory",
                    type = "buttons",
                    buttons = {
                        { key = "Active", text = "Active" }
                    }
                },
                {
                    key = "Texture",
                    label = "Texture",
                    type = "input",
                    default = "",
                    placeholder = "rbxassetid:// or ID"
                },
                {
                    key = "TextureScale",
                    label = "Texture Scale",
                    type = "input",
                    default = "1",
                    classicLabel = "Tex. Scale"
                },
                -- TypeDataMatte.BACK_FACES: the axis a DoubleSided mesh is mirrored along
                -- for its other side.
                {
                    key = "BackFaces",
                    label = "Back Faces",
                    type = "dropdown",
                    options = { "Auto", "Off", "X", "Y", "Z" },
                    default = "Auto"
                },
                -- TypeDataMatte.VIEW_MODES: where the picture is sorted against the
                -- world.
                {
                    key = "ViewMode",
                    label = "View Mode",
                    type = "dropdown",
                    options = { "Tilted", "Semi Tilt", "Middle", "Front", "On Top" },
                    default = "Tilted"
                },
                { key = "Brightness", label = "Brightness", type = "graph" },
                { key = "Transparency", label = "Transparency", type = "graph" },
                { key = "Color", label = "Color", type = "color" }
            }
        },
        -- The frames are the numbered Decals of the item's MatteFlipbooks folder; the
        -- Inventory fills it.
        {
            name = "Flipbook",
            collapsed = true,
            rows = {
                {
                    key = "FlipbookMode",
                    label = "Mode",
                    type = "dropdown",
                    options = { "None", "OneShot", "Loop", "PingPong" },
                    default = "OneShot"
                },
                -- The flipbook's clock over the play: flat holds a frame, a ramp from 0
                -- to 1 is the play's own time.
                { key = "FlipbookTime", label = "Timeline", type = "graph" },
                {
                    key = "FlipbookFramerate",
                    label = "Framerate",
                    type = "input",
                    default = "30, 30",
                    placeholder = "min, max"
                },
                { key = "FlipbookStartRandom", label = "Start Random", type = "toggle" },
                { key = "FlipbookReverse", label = "Reverse", type = "toggle" }
            }
        },
        -- The mask cuts the shapes away where its texture is opaque. Its frames are the
        -- numbered Decals of the item's MatteMaskFlipbooks folder.
        {
            name = "Mask",
            collapsed = true,
            rows = {
                {
                    key = "MaskActive",
                    label = "Inventory",
                    type = "buttons",
                    buttons = { { key = "Active", text = "Active" } }
                },
                {
                    key = "MaskTexture",
                    label = "Texture",
                    type = "input",
                    default = "",
                    placeholder = "rbxassetid:// or ID"
                },
                { key = "MaskScale", label = "Scale", type = "input", default = "1" },
                -- The rim round the holes: the mask texture's own colour where it is half
                -- see-through.
                { key = "MaskEdgeColor", label = "Edge Color", type = "color" },
                {
                    key = "MaskEdgeBrightness",
                    label = "Edge Brightness",
                    type = "graph",
                    classicLabel = "Edge Bright."
                },
                {
                    key = "MaskFlipbookMode",
                    label = "Flipbook",
                    type = "dropdown",
                    options = { "None", "OneShot", "Loop", "PingPong" },
                    default = "OneShot"
                },
                { key = "MaskFlipbookTime", label = "Timeline", type = "graph" },
                {
                    key = "MaskFlipbookFramerate",
                    label = "Framerate",
                    type = "input",
                    default = "30, 30",
                    placeholder = "min, max"
                },
                { key = "MaskFlipbookStartRandom", label = "Start Random", type = "toggle" },
                { key = "MaskFlipbookReverse", label = "Reverse", type = "toggle" }
            }
        },
        -- Pool off: a play keeps nothing for the next one; every emit builds its layers
        -- anew.
        {
            name = "Advanced",
            collapsed = true,
            rows = {
                { key = "Pool", label = "Pool", type = "toggle" }
            }
        }
    }
    refs.MatteSection, refs.Matte = W.buildTypeSection(scroll, "Mattes", matteDefs, 3)
    refs.MatteSection.Visible = false
end

return BuildPropertiesMatte
