--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    TypeDataContainer: Container type definition, a transformed Part or Attachment that draws nothing
    itself and drives the ParticleEmitters, Beams and Trails of its emitted RenderTemplate clone, and
    the items that clone carries, from its own graphs (runtime in Modules/Part/Container/). Merged into
    TypeData.Types at the bottom of TypeData.luau.
    Graph keys carry the prefix Drive so generic code (Timescale override, the Resize tool's
    scaleGraphs, the item's loop Rate) never takes one for the item's own property.
]]

local Container = {}

-- Stored as the panel's Mode dropdown shows them; Container/Clock compares these strings.
Container.MODES = { "Absolute", "Relative", "Relative Lifetime", "Relative Span" }

-- What DriveColor does to an emitter's Color (Container/Colors).
Container.COLOR_MODES = { "Recolor", "Colorize", "Shift", "Tint" }

-- The kinds of thing a Container drives, and so the kinds a property can be kept from.
-- Reactor: a Force the Container carries and the Reactor pieces it reaches. Only
-- Transparency acts on Part and Effect (Container/Fade): Part the plain parts, decals and
-- textures of a copy (a Model's included), Effect the rigs, Mattes, Highlights,
-- Distortions, ImageLabels and lights.
Container.APPLY_KINDS = { "Emitter", "Mesh", "Beam", "Trail", "Reactor", "Part", "Effect" }
-- Panel row -> the Drive keys it stands for. A row's asterisk sets the config attribute <row>
-- .. "Skip": the kinds its keys are NOT applied to, comma separated; absent = all.
Container.SKIP_ROWS = {
    DriveRate = { "DriveRate" },
    DriveScale = { "DriveScale" },
    DriveTimescale = { "DriveTimescale" },
    DriveBrightness = { "DriveBrightness" },
    DriveSpread = { "DriveSpreadX", "DriveSpreadY" },
    DriveLightInfluence = { "DriveLightInfluence" },
    DriveLightEmission = { "DriveLightEmission" },
    DriveColor = { "DriveColor" },
    DriveTransparency = { "DriveTransparency" }
}

-- Graph key -> what it does to the emitter's own value (Container/Drive reads this
-- table). "fade": opacities multiply (Container/Fade); 0 leaves the value alone.
Container.DRIVE_GRAPHS = {
    DriveRate = "multiply",
    DriveScale = "multiply",
    DriveTimescale = "multiply",
    DriveBrightness = "multiply",
    DriveSpreadX = "add",
    DriveSpreadY = "add",
    DriveLightInfluence = "add",
    DriveLightEmission = "add",
    DriveTransparency = "fade"
}

Container.ContainerProperties = {
    -- Which clock each driven emitter reads the graphs on.
    Mode = { type = "string", default = "Absolute" },
    -- The container's own length in seconds, rolled once per play.
    Lifetime = { type = "NumberRange", default = NumberRange.new(1), nonNegative = true },
    -- Plays per second while Enabled.
    Rate = { type = "number", default = 2 },
    Enabled = { type = "boolean", default = false },

    -- Multipliers: 1 leaves the emitter's own value alone.
    DriveRate = { type = "NumberSequence", default = NumberSequence.new(1), nonNegative = true },
    DriveScale = { type = "NumberSequence", default = NumberSequence.new(1), nonNegative = true },
    DriveTimescale = { type = "NumberSequence", default = NumberSequence.new(1), nonNegative = true },
    DriveBrightness = { type = "NumberSequence", default = NumberSequence.new(1), nonNegative = true },
    -- Offsets: 0 leaves the emitter's own value alone. Spread is in degrees.
    DriveSpreadX = { type = "NumberSequence", default = NumberSequence.new(0) },
    DriveSpreadY = { type = "NumberSequence", default = NumberSequence.new(0) },
    DriveLightInfluence = { type = "NumberSequence", default = NumberSequence.new(0) },
    DriveLightEmission = { type = "NumberSequence", default = NumberSequence.new(0) },

    -- The colour the emitters are driven by over the play, and how. White changes
    -- nothing.
    DriveColor = { type = "ColorSequence", default = ColorSequence.new(Color3.new(1, 1, 1)) },
    ColorMode = { type = "string", default = "Recolor" },
    -- Fades everything the Container holds, nested Containers' contents too: 0 nothing, 1
    -- hidden. Optional: Fix does not ask for it.
    DriveTransparency = {
        type = "NumberSequence",
        default = NumberSequence.new(0),
        nonNegative = true,
        optional = true
    }
}

Container.Types = {
    Container = {
        -- IsContainer is stamped by Actions.TransformSelectionAsContainer BEFORE
        -- Transform; the config-child requirement keeps this apart from the Part and
        -- Attachment classChecks (which exclude IsContainer).
        classCheck = function(item)
            return (item:IsA("BasePart") or item:IsA("Attachment"))
                and item:GetAttribute("IsContainer") == true
                and item:FindFirstChild("PartIcleProperties") ~= nil
        end,
        pDataType = "Container",
        uiSection = "Containers",
        properties = Container.ContainerProperties,

        resize = {},
        retime = {
            multiplyNumbers = { "Rate" },
            divideRanges = { "Lifetime" }
        },
        clipboard = {
            { name = "Emission", props = { "Rate", "Lifetime", "Mode", "EmitCount", "EmitDelay" } },
            {
                name = "Drive",
                props = {
                    "DriveRate",
                    "DriveScale",
                    "DriveTimescale",
                    "DriveBrightness",
                    "DriveSpreadX",
                    "DriveSpreadY",
                    "DriveLightInfluence",
                    "DriveLightEmission",
                    "DriveColor",
                    "ColorMode",
                    "DriveTransparency"
                }
            }
        }
    }
}

return Container
