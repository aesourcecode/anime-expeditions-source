--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- BuildPropertiesScreen - Properties panel sections for the screen types (Blur, Bloom,
-- ColorCorrection, Atmosphere, ImageLabel), built by BuildProperties.

local W = require(script.Parent.Widgets)
local WidgetEvents = require(script.Parent.WidgetEvents)
local BuildPropertiesScreen = {}

local function appendEventsTo(typeRefs, section, typeName)
    if not section then
        return
    end
    local body = section:FindFirstChild("Body") or section
    typeRefs.Events = WidgetEvents.buildEventsSection(body, typeName, 100)
end

local function screenEmission()
    return {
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
            { key = "EmitMode", label = "Type", type = "dropdown", options = { "Auto", "Burst" }, default = "Auto" },
            { key = "Rate", label = "Rate", type = "input", default = "10" },
            { key = "Lifetime", label = "Lifetime", type = "input", default = "1, 1", placeholder = "min, max" },
            { key = "Linger", label = "Linger", type = "input", default = "0" },
            { key = "Timescale", label = "Timescale", type = "graph" }
        }
    }
end

local function screenAdvanced()
    return {
        name = "Advanced",
        collapsed = true,
        rows = {
            { key = "Keyframes", label = "Anim. Steps", type = "input", default = "100" },
            {
                key = "EmitParent",
                label = "Emit Into",
                type = "path",
                config = { kind = "instance-picker", objectValue = "EmitParent", acceptAnyInstance = true }
            }
        }
    }
end

-- Only ImageLabel has a texture to preload.
local function imageLabelAdvanced()
    return {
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
            { key = "PreloadTexture", label = "Preload Texture", type = "toggle" }
        }
    }
end

function BuildPropertiesScreen.buildSections(scroll, refs)
    local blurDefs = {
        screenEmission(),
        { name = "Appearance", rows = { { key = "Size", label = "Size", type = "graph" } } },
        screenAdvanced()
    }
    refs.BlurSection, refs.Blur = W.buildTypeSection(scroll, "Blurs", blurDefs, 7)
    refs.BlurSection.Visible = false
    appendEventsTo(refs.Blur, refs.BlurSection, "Blur")

    local bloomDefs = {
        screenEmission(),
        {
            name = "Appearance",
            rows = {
                { key = "Intensity", label = "Intensity", type = "graph" },
                { key = "Size", label = "Size", type = "graph" },
                { key = "Threshold", label = "Threshold", type = "graph" }
            }
        },
        screenAdvanced()
    }
    refs.BloomSection, refs.Bloom = W.buildTypeSection(scroll, "Blooms", bloomDefs, 8)
    refs.BloomSection.Visible = false
    appendEventsTo(refs.Bloom, refs.BloomSection, "Bloom")

    local ccDefs = {
        screenEmission(),
        {
            name = "Appearance",
            rows = {
                { key = "Brightness", label = "Brightness", type = "graph" },
                { key = "Contrast", label = "Contrast", type = "graph" },
                { key = "Saturation", label = "Saturation", type = "graph" },
                { key = "TintColor", label = "TintColor", type = "color" }
            }
        },
        screenAdvanced()
    }
    refs.ColorCorrectionSection, refs.ColorCorrection = W.buildTypeSection(scroll, "ColorCorrections", ccDefs, 9)
    refs.ColorCorrectionSection.Visible = false
    appendEventsTo(refs.ColorCorrection, refs.ColorCorrectionSection, "ColorCorrection")

    local atmDefs = {
        screenEmission(),
        {
            name = "Appearance",
            rows = {
                { key = "Density", label = "Density", type = "graph" },
                { key = "Offset", label = "Offset", type = "graph" },
                { key = "Glare", label = "Glare", type = "graph" },
                { key = "Haze", label = "Haze", type = "graph" },
                { key = "Color", label = "Color", type = "color" },
                { key = "Decay", label = "Decay", type = "color" }
            }
        },
        screenAdvanced()
    }
    refs.AtmosphereSection, refs.Atmosphere = W.buildTypeSection(scroll, "Atmospheres", atmDefs, 10)
    refs.AtmosphereSection.Visible = false
    appendEventsTo(refs.Atmosphere, refs.AtmosphereSection, "Atmosphere")

    -- Position / Size take "ScaleX, OffsetX, ScaleY, OffsetY"; AnchorPoint / Acceleration
    -- take "x, y". Grid "cols, rows" is two attributes (GridCols, GridRows); a frame's
    -- pixel size is worked out at emit from the sheet's size (ImageSheetSize).
    local imageLabelDefs = {
        screenEmission(),
        {
            name = "Spawn",
            rows = {
                {
                    key = "Position",
                    label = "Position",
                    type = "input",
                    default = "0.5, 0, 0.5, 0",
                    placeholder = "sx, ox, sy, oy"
                },
                {
                    key = "ImgSize",
                    label = "Size",
                    type = "input",
                    default = "0, 100, 0, 100",
                    placeholder = "sx, ox, sy, oy"
                },
                { key = "SizeScale", label = "Size Scale", type = "axis_graph_select", axes = { "X", "Y" } },
                {
                    key = "AnchorPoint",
                    label = "AnchorPoint",
                    type = "input",
                    default = "0.5, 0.5",
                    placeholder = "x, y"
                },
                { key = "ZIndex", label = "ZIndex", type = "input", default = "1" },
                { key = "RotRange", label = "Rotation", type = "input", default = "0, 0", placeholder = "min, max" }
            }
        },
        {
            name = "Motion",
            rows = {
                {
                    key = "EmissionAngle",
                    label = "EmissionAngle",
                    type = "input",
                    default = "90",
                    placeholder = "degrees"
                },
                { key = "SpreadAngle", label = "SpreadAngle", type = "input", default = "0", placeholder = "degrees" },
                { key = "Speed", label = "Speed (x100 px/s)", type = "graph" },
                {
                    key = "Acceleration",
                    label = "Acceleration",
                    type = "input",
                    default = "0, 0",
                    placeholder = "x, y"
                },
                { key = "Drag", label = "Drag", type = "input", default = "0" },
                { key = "InvertMotion", label = "Reverse Motion", type = "toggle" },
                {
                    key = "RotMode",
                    label = "Rot Mode",
                    type = "dropdown",
                    options = { "OverLife", "Speed" },
                    default = "OverLife"
                },
                { key = "RotSpeed", label = "Rot Speed", type = "graph" }
            }
        },
        {
            name = "Appearance",
            rows = {
                { key = "Image", label = "Image", type = "input", placeholder = "rbxassetid://" },
                { key = "ImageColor3", label = "ImageColor", type = "color" },
                { key = "ImageTransparency", label = "Transparency", type = "graph" },
                { key = "BackgroundColor3", label = "BG Color", type = "color" },
                { key = "BackgroundTransparency", label = "BG Transparency", type = "graph" },
                {
                    key = "ScaleType",
                    label = "ScaleType",
                    type = "dropdown",
                    options = { "Stretch", "Slice", "Tile", "Fit", "Crop" },
                    default = "Stretch"
                },
                {
                    key = "ResampleMode",
                    label = "ResampleMode",
                    type = "dropdown",
                    options = { "Default", "Pixelated" },
                    default = "Default"
                }
            }
        },
        {
            name = "Flipbook",
            collapsed = true,
            rows = {
                {
                    key = "FlipbookSource",
                    label = "Source",
                    type = "dropdown",
                    options = { "Decals", "Spritesheet" },
                    default = "Decals"
                },
                -- Enum.ParticleFlipbookMode names: the same list as the PE's FlipbookMode
                -- row (BuildPropertiesDefs).
                {
                    key = "FlipbookMode",
                    label = "Play Mode",
                    type = "dropdown",
                    options = { "Loop", "OneShot", "PingPong", "Random" },
                    default = "Loop"
                },
                {
                    key = "Grid",
                    label = "Grid",
                    type = "input",
                    default = "8, 8",
                    placeholder = "cols, rows"
                },
                { key = "FlipbookFramerate", label = "Framerate", type = "input", default = "10" },
                { key = "FlipbookStartRandom", label = "StartRandom", type = "toggle" },
                { key = "FlipbookReverse", label = "Reverse", type = "toggle" }
            }
        },
        imageLabelAdvanced()
    }
    refs.ImageLabelSection, refs.ImageLabel = W.buildTypeSection(scroll, "ImageLabels", imageLabelDefs, 11)
    refs.ImageLabelSection.Visible = false
    appendEventsTo(refs.ImageLabel, refs.ImageLabelSection, "ImageLabel")
    -- Grid is for a Spritesheet only: hidden until Populate shows it for FlipbookSource =
    -- Spritesheet.
    if refs.ImageLabel.Grid and refs.ImageLabel.Grid.input then
        refs.ImageLabel.Grid.row.Visible = false
    end
end

return BuildPropertiesScreen
