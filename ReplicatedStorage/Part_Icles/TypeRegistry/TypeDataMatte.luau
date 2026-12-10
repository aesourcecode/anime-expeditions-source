--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    TypeDataMatte  -  Matte type definition: a transformed Part that draws nothing itself and
    shows the mesh part-icles nested in it as windows onto one picture (runtime in
    Modules/Part/Matte/). Merged into TypeData.Types at the bottom of TypeData.luau.
]]

local Matte = {}

-- Stored as the panel's Back Faces dropdown shows them; Matte/Sides.CHOICES repeats these
-- strings.
Matte.BACK_FACES = { "Auto", "Off", "X", "Y", "Z" }
-- Stored as the panel's View Mode dropdown shows them; Matte/View.MODES repeats these
-- strings.
Matte.VIEW_MODES = { "Tilted", "Semi Tilt", "Middle", "Front", "On Top" }
-- Stored as the panel's Flipbook Mode dropdown shows them; Modules/Part/Flipbook reads
-- Loop and PingPong and plays anything else once over the Lifetime. None plays no
-- flipbook.
Matte.FLIPBOOK_MODES = { "None", "OneShot", "Loop", "PingPong" }

Matte.MatteProperties = {
    -- The play's length in seconds, rolled once per play; the graphs below run over it.
    Lifetime = { type = "NumberRange", default = NumberRange.new(2), nonNegative = true },
    -- Plays per second while Enabled.
    Rate = { type = "number", default = 1 },
    Enabled = { type = "boolean", default = false },

    -- The picture the shapes show. Stored on the item's MatteField child as well
    -- (Matte/Field): a game script cannot put a texture on it.
    Texture = { type = "string", default = "" },
    -- How tall the picture is laid, in view heights: 1 is as tall as the screen, 0.25
    -- repeats it four times up the screen.
    TextureScale = { type = "number", default = 1, nonNegative = true },
    -- The axis a DoubleSided mesh is mirrored along to show its other side (Matte/Sides).
    BackFaces = { type = "string", default = "Auto" },
    -- Where the picture is sorted against the world (Matte/View.MODES): on each mesh's
    -- own sheet, or on one sheet for them all: tilted into a face of the box around them,
    -- or facing the camera at their middle, in front of them, or at the camera.
    ViewMode = { type = "string", default = "Tilted" },
    -- Keeps a play's layers and textures for the item's next play (Matte/LayerPool,
    -- Matte/Looks). Off, every play builds its own and destroys them when it ends.
    Pool = { type = "boolean", default = true, optional = true },

    -- The frames are the numbered Decals of the item's MatteFlipbooks folder
    -- (Matte/Field).
    FlipbookMode = { type = "string", default = "OneShot" },
    -- The flipbook's own clock over the play: 0 is the play's start, 1 its end. Flat
    -- holds a frame, steeper plays faster, and the plain ramp from 0 to 1 is the play's
    -- own time.
    FlipbookTime = { type = "NumberSequence", default = NumberSequence.new(0, 1), nonNegative = true },
    FlipbookFramerate = { type = "NumberRange", default = NumberRange.new(30), nonNegative = true },
    FlipbookStartRandom = { type = "boolean", default = false },
    FlipbookReverse = { type = "boolean", default = false },

    -- The mask stands in front of the shapes and cuts them away where its texture is
    -- opaque (Matte/Field). Its frames are the numbered Decals of the item's
    -- MatteMaskFlipbooks folder.
    MaskTexture = { type = "string", default = "" },
    MaskScale = { type = "number", default = 1, nonNegative = true },
    -- Where the mask's texture is neither opaque nor see-through its own colour shows:
    -- the rim round a dissolve's holes. The colour tints that rim, the brightness
    -- multiplies the Matte's Brightness for it alone, so above 1 the rim glows where the
    -- place has a BloomEffect.
    MaskEdgeColor = { type = "ColorSequence", default = ColorSequence.new(Color3.new(1, 1, 1)) },
    MaskEdgeBrightness = { type = "NumberSequence", default = NumberSequence.new(1), nonNegative = true },
    MaskFlipbookMode = { type = "string", default = "OneShot" },
    MaskFlipbookTime = { type = "NumberSequence", default = NumberSequence.new(0, 1), nonNegative = true },
    MaskFlipbookFramerate = { type = "NumberRange", default = NumberRange.new(30), nonNegative = true },
    MaskFlipbookStartRandom = { type = "boolean", default = false },
    MaskFlipbookReverse = { type = "boolean", default = false },
    -- Which of the two an Inventory insert fills: every active one, the picture when
    -- neither is (the plugin's panel and Inventory alone read these, as a decal layer's
    -- LayerActive).
    PictureActive = { type = "boolean", default = true },
    MaskActive = { type = "boolean", default = false },

    -- Above 1 glows where the place has a BloomEffect.
    Brightness = { type = "NumberSequence", default = NumberSequence.new(1), nonNegative = true },
    -- Fades the whole layer: 0 is solid, 1 is gone.
    Transparency = { type = "NumberSequence", default = NumberSequence.new(0), nonNegative = true },
    -- Tints the picture; white leaves it as it is.
    Color = { type = "ColorSequence", default = ColorSequence.new(Color3.new(1, 1, 1)) }
}

Matte.Types = {
    Matte = {
        -- IsMatte is stamped by Actions.TransformSelectionAsMatte BEFORE Transform; the
        -- config-child requirement keeps this disjoint from the Part classCheck during
        -- the transform.
        classCheck = function(item)
            return item:IsA("BasePart")
                and item:GetAttribute("IsMatte") == true
                and item:FindFirstChild("PartIcleProperties") ~= nil
        end,
        pDataType = "Matte",
        uiSection = "Mattes",
        properties = Matte.MatteProperties,

        resize = {},
        retime = {
            multiplyNumbers = { "Rate" },
            divideRanges = { "Lifetime" },
            multiplyRanges = { "FlipbookFramerate", "MaskFlipbookFramerate" }
        },
        clipboard = {
            { name = "Emission", props = { "Rate", "Lifetime", "EmitCount", "EmitDelay" } },
            {
                name = "Look",
                props = { "Texture", "TextureScale", "BackFaces", "ViewMode", "Brightness", "Transparency", "Color" }
            },
            {
                name = "Flipbook",
                props = {
                    "FlipbookMode",
                    "FlipbookTime",
                    "FlipbookFramerate",
                    "FlipbookStartRandom",
                    "FlipbookReverse"
                }
            },
            {
                name = "Mask",
                props = {
                    "MaskTexture",
                    "MaskScale",
                    "MaskEdgeColor",
                    "MaskEdgeBrightness",
                    "MaskFlipbookMode",
                    "MaskFlipbookTime",
                    "MaskFlipbookFramerate",
                    "MaskFlipbookStartRandom",
                    "MaskFlipbookReverse"
                }
            },
            { name = "Advanced", props = { "Pool" } }
        }
    }
}

return Matte
