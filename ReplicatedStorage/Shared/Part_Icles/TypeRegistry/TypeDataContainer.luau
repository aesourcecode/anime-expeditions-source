--[[
    TypeDataContainer  -  Container type definition: a transformed Part or Attachment that draws
    nothing itself and drives the ParticleEmitters, Beams and Trails of its emitted RenderTemplate
    clone, and the items that clone carries, from its own graphs (runtime in Modules/Part/Container/). Merged into TypeData.Types at the bottom
    of TypeData.luau (TypeDataRocks pattern).
    Graph keys carry the prefix Drive so generic code (the Timescale override, the Resize tool's
    scaleGraphs, the item's own loop Rate) never takes one for the item's own property.
]]

local Container = {}

-- Stored as the panel's Mode dropdown shows them; Container/Clock compares these strings.
Container.MODES = { "Absolute", "Relative", "Relative Lifetime", "Relative Span" }

-- What DriveColor does to an emitter's Color (Container/Colors), as the panel lists them.
Container.COLOR_MODES = { "Recolor", "Colorize", "Shift", "Tint" }

-- The kinds of thing a Container drives, and so the kinds a property can be kept from.
-- Reactor: a Force the Container carries and the Reactor pieces that Force reaches.
Container.APPLY_KINDS = { "Emitter", "Mesh", "Beam", "Trail", "Reactor" }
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
    DriveColor = { "DriveColor" }
}

-- Graph key -> what it does to the emitter's own value. Container/Drive reads this table.
Container.DRIVE_GRAPHS = {
    DriveRate = "multiply",
    DriveScale = "multiply",
    DriveTimescale = "multiply",
    DriveBrightness = "multiply",
    DriveSpreadX = "add",
    DriveSpreadY = "add",
    DriveLightInfluence = "add",
    DriveLightEmission = "add"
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
    ColorMode = { type = "string", default = "Recolor" }
}

Container.Types = {
    Container = {
        -- IsContainer is stamped by Actions.TransformSelectionAsContainer BEFORE
        -- Transform; the config-child requirement keeps this disjoint from the Part and
        -- Attachment classChecks, which exclude IsContainer, during the transform window.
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
                    "ColorMode"
                }
            }
        }
    }
}

return Container
