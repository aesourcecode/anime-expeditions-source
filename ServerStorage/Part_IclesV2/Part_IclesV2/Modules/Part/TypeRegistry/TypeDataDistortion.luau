--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    TypeDataDistortion: Distortion type definition (screen-space glass distortion canvas; runtime in
    Modules/Part/Distortion/). Merged into TypeData.Types at the bottom of TypeData.luau.

    A Distortion item is a transformed BasePart marked by the IsDistortion attribute. Every active
    effect sums its height field into ONE shared camera-locked glass plane (Distortion/Canvas.luau):
    overlapping glass planes cull each other, so per-effect planes cannot exist.
]]

local Distortion = {}

Distortion.DistortionProperties = {
    -- Screen-space quantities are in plane UV units (the canvas is 8x5 plane-studs),
    -- world-scale-invariant.
    FieldKind = { type = "string", default = "Ripple" },
    -- Vertex displacement over life, slope-normalized at write time so strength is FOV-
    -- and wavelength-invariant.
    Amplitude = { type = "NumberSequence", default = NumberSequence.new(0.5), nonNegative = true },
    Wavelength = { type = "number", default = 1.5, nonNegative = true },
    -- SIGNED: negative = inward ripple / reversed wave / reversed scroll.
    Speed = { type = "number", default = 3 },
    -- Degrees; Wave travel and Noise scroll direction.
    Direction = { type = "number", default = 0 },
    NoiseScale = { type = "number", default = 2, nonNegative = true },
    -- Bulge/Pinch dome radius (UV studs).
    LensRadius = { type = "number", default = 1.5, nonNegative = true },

    -- WorldPoint: the item's live position (or nested clone, or Events AtPosition
    -- override) projected each frame. ScreenCenter: fixed centre.
    EpicenterMode = { type = "string", default = "WorldPoint" },
    -- Camera-to-epicenter linear attenuation in world studs; 0 = global (ShakeFalloff
    -- semantics).
    Falloff = { type = "number", default = 0, nonNegative = true },

    -- Glass Transparency over life: 1 invisible, about 0.5-0.75 peak refraction, below
    -- 0.5 dark semi-mirror, above 1 an overdrive request (effective about 4-10).
    -- MIN-composed across active effects. The default fades out so the plane never pops.
    Transparency = { type = "NumberSequence", default = NumberSequence.new(0.3, 1), nonNegative = true },
    -- Software gain on this item's height contribution.
    Strength = { type = "number", default = 1, nonNegative = true },
    -- Transparency>1 overdrive request (effective 4..10; 0 = off). Plane-global, composed
    -- by MAX; vetoed unless EVERY active effect opted in via AllowOverdrive.
    Amplify = { type = "number", default = 0, nonNegative = true },
    AllowOverdrive = { type = "boolean", default = false },
    -- Mesh grid width in verts (height keeps the 24:14 aspect). The plane is shared: the
    -- highest active request wins and never downgrades until teardown. Cost is quadratic
    -- (OptCalc reflects it).
    Resolution = { type = "number", default = 24, nonNegative = true },

    -- Standard timing family; negative Timescale segments run the animation backward.
    Timescale = { type = "NumberSequence", default = NumberSequence.new(1) },
    Lifetime = { type = "NumberRange", default = NumberRange.new(0.5) },
    Rate = { type = "number", default = 10 },
    Enabled = { type = "boolean", default = false },
    TotalKeyFrames = { type = "number", default = 100 }
}

Distortion.Types = {
    Distortion = {
        -- IsDistortion is stamped by Actions.TransformSelectionAsDistortion BEFORE
        -- Transform; the config-child requirement keeps this apart from Part's classCheck
        -- (getTypeFor iterates unordered).
        classCheck = function(item)
            return item:IsA("BasePart")
                and item:GetAttribute("IsDistortion") == true
                and item:FindFirstChild("PartIcleProperties") ~= nil
        end,
        pDataType = "Distortion",
        uiSection = "Distortions",
        properties = Distortion.DistortionProperties,

        -- Screen-space props (Amplitude/Wavelength/LensRadius) are world-scale-invariant;
        -- only Falloff scales.
        resize = {
            scaleNumbers = { "Falloff" }
        },
        retime = {
            multiplyNumbers = { "Rate", "Speed" },
            divideRanges = { "Lifetime" }
        },
        clipboard = {
            {
                name = "Emission",
                props = { "Rate", "Lifetime", "Timescale", "EmitCount", "EmitDelay", "EmitDuration" }
            },
            {
                name = "Field",
                props = { "FieldKind", "Amplitude", "Wavelength", "Speed", "Direction", "NoiseScale", "LensRadius" }
            },
            {
                name = "Screen",
                props = {
                    "EpicenterMode",
                    "Falloff",
                    "Strength",
                    "Transparency",
                    "Amplify",
                    "AllowOverdrive",
                    "Resolution"
                }
            },
            { name = "Advanced", props = { "TotalKeyFrames" } },
            { name = "Events", props = { "OnEmit", "OnDeath", "OnDestruction" } }
        }
    }
}

return Distortion
