--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    TypeDataReactor: Reactor type definition, a transformed Model or Part whose parts are pieces that
    Forces push (runtime in Modules/Part/Reactor/). Merged into TypeData.Types at the bottom of
    TypeData.luau. A Reactor has no RenderTemplate and emits nothing: a play moves unsaved stand-ins
    of its parts.

    giveTo(typeDef) hands a part-icle type the settings its emitted copy reacts by
    (Modules/Part/Reactor/HandOver); TypeData.luau calls it for the Part type at the merge.
]]

local Reactor = {}

-- Stored as the panel's dropdowns show them; Reactor/Play and Reactor/Pieces compare
-- these strings.
Reactor.AFTER = { "Stay", "Fade", "Return" }
Reactor.BREAK = { "None", "Blocks", "Shards" }
Reactor.SHARD_PATTERNS = { "Even", "Around hit", "Cracks" }
Reactor.SCATTER_TURN = { "Upright", "Any way" }
Reactor.SCATTER_SHAPES = { "Box", "Circle", "Region shape" }

-- What a part-icle that becomes a Reactor keeps on its own config, under the Reactor's
-- names (GetDataRig.readReacting reads them). Collapse and Scatter are left out: every
-- piece of an emitted copy is let go, and Scatter fills a standing Reactor.
Reactor.PARTICLE_KEYS = {
    "Hold",
    "HoldSpread",
    "Group",
    "MaxPieces",
    "Break",
    "Pieces",
    "ShardPattern",
    "Gravity",
    "Bounciness",
    "Friction",
    "TumbleSpeed",
    "MaxAirTime",
    "After",
    "AfterDelay",
    "AfterTime"
}
-- A copy is never a ground, so the cracked-ground pattern is not offered.
Reactor.PARTICLE_PATTERNS = { "Even", "Around hit" }

Reactor.ReactorProperties = {
    -- Shown as "Resistance" and "Resistance Randomness" (BuildPropertiesReactor,
    -- ToolPanels.DISPLAY_NAMES). The throw, in studs, a piece shrugs off.
    Hold = { type = "number", default = 0, nonNegative = true },
    -- Spread of Hold from piece to piece, 0 to 1: at 0.3 a piece holds 0.7 to 1.3 of it.
    HoldSpread = { type = "number", default = 0.3, nonNegative = true },
    -- None: every part moves whole. Blocks: each part is cut into about Pieces blocks,
    -- near cubes (Reactor/Dice). Shards: each part is cut by the engine into about Pieces
    -- fragments (Reactor/Shards); a Part carrying a mesh and a truss still move whole.
    Break = { type = "string", default = "None" },
    -- Blocks or shards per part, at most Reactor/Sites.MAX, fewer for a very small part.
    Pieces = { type = "number", default = 50, nonNegative = true },
    -- Even: shards of one size, cut ahead. Around hit: small near the first Force, large
    -- away; cut when that Force arrives, so the answer is a few frames late. Cracks:
    -- cracked ground around the first Force out to its Range: a crust of pieces in rings
    -- over a base that never moves.
    ShardPattern = { type = "string", default = "Even" },
    -- A piece left with nothing under or beside it that reaches the ground falls
    -- (Reactor/Support). One that floats from the start never falls.
    Collapse = { type = "boolean", default = true },
    -- Forces whose Group is empty or equal to this reach the Reactor.
    Group = { type = "string", default = "" },

    -- Rolled once per piece when first pushed; same names and meanings as Rocks.
    Gravity = { type = "NumberRange", default = NumberRange.new(196.2) },
    Bounciness = { type = "NumberRange", default = NumberRange.new(0.3, 0.5), nonNegative = true },
    Friction = { type = "NumberRange", default = NumberRange.new(0.5, 0.7), nonNegative = true },
    TumbleSpeed = { type = "NumberRange", default = NumberRange.new(90, 360) },
    -- Seconds a piece may stay in the air, at least 1: its path looks for ground that
    -- long; a piece still airborne after it is taken away.
    MaxAirTime = { type = "number", default = 15, nonNegative = true },

    -- When every piece rests: Stay, Fade (sink away) or Return (the flight played
    -- backwards).
    After = { type = "string", default = "Stay" },
    -- Seconds between the last piece resting and the Fade or Return.
    AfterDelay = { type = "number", default = 2, nonNegative = true },
    -- Seconds the Fade or Return takes.
    AfterTime = { type = "number", default = 1.5, nonNegative = true },

    -- The Scatter section's recipe (plugin: Modules/Scatter); the runtime does not read
    -- these.
    ScatterCount = { type = "number", default = 40, nonNegative = true },
    -- Clear ground between two placed pieces, in studs.
    ScatterSpacing = { type = "number", default = 1, nonNegative = true },
    -- Upright: turned about the vertical only. Any way: turned freely.
    ScatterTurn = { type = "string", default = "Upright" },
    -- Each piece's size, as a share of the source's.
    ScatterSize = { type = "NumberRange", default = NumberRange.new(0.8, 1.2), nonNegative = true },
    -- The same Seed places the same field.
    ScatterSeed = { type = "number", default = 1 },
    -- The outline pieces are kept to: the Region's box, the circle that fits it, or the
    -- Region part's shape. Hollow is the share of a Circle's radius left empty.
    ScatterShape = { type = "string", default = "Box" },
    ScatterHollow = { type = "number", default = 0, nonNegative = true },

    -- The most pieces of this Reactor out of place at once.
    MaxPieces = { type = "number", default = 800, nonNegative = true }
}

Reactor.Types = {
    Reactor = {
        -- IsReactor is stamped by Actions.TransformSelectionAsReactor BEFORE Transform;
        -- the config-child requirement keeps this apart from the Part and Model
        -- classChecks (which exclude IsReactor).
        classCheck = function(item)
            return (item:IsA("Model") or item:IsA("BasePart"))
                and item:GetAttribute("IsReactor") == true
                and item:FindFirstChild("PartIcleProperties") ~= nil
        end,
        pDataType = "Reactor",
        uiSection = "Reactors",
        properties = Reactor.ReactorProperties,

        resize = {
            scaleNumbers = { "Hold", "ScatterSpacing" },
            scaleRanges = { "Gravity" }
        },
        retime = {
            multiplyRanges = { "TumbleSpeed" },
            squareRanges = { "Gravity" },
            divideNumbers = { "AfterDelay", "AfterTime", "MaxAirTime" }
        },
        clipboard = {
            { name = "Response", props = { "Hold", "HoldSpread", "Group", "MaxPieces" } },
            { name = "Break", props = { "Break", "Pieces", "ShardPattern", "Collapse" } },
            { name = "Motion", props = { "Gravity", "Bounciness", "Friction", "TumbleSpeed", "MaxAirTime" } },
            { name = "After", props = { "After", "AfterDelay", "AfterTime" } },
            {
                name = "Scatter",
                props = {
                    "ScatterShape",
                    "ScatterHollow",
                    "ScatterCount",
                    "ScatterSpacing",
                    "ScatterTurn",
                    "ScatterSize",
                    "ScatterSeed"
                }
            }
        }
    }
}

-- Gives a part-icle type the switch, Reacts, and PARTICLE_KEYS with the Reactor's
-- definitions. Each is optional (TypeData.luau): absent means default, so an item without
-- them has nothing to Fix. The clipboard group is borrowed (PropertyCatalog.merge), so
-- each keeps its category.
function Reactor.giveTo(typeDef)
    local taken = {}
    local group = { name = "Reactor", props = { "Reacts" }, borrowed = true }
    typeDef.properties.Reacts = { type = "boolean", default = false, optional = true }
    for _, key in ipairs(Reactor.PARTICLE_KEYS) do
        local definition = table.clone(Reactor.ReactorProperties[key])
        definition.optional = true
        typeDef.properties[key] = definition
        taken[key] = true
        table.insert(group.props, key)
    end

    local own = Reactor.Types.Reactor
    for _, tool in ipairs({ "resize", "retime" }) do
        typeDef[tool] = typeDef[tool] or {}
        for listName, keys in pairs(own[tool]) do
            for _, key in ipairs(keys) do
                if taken[key] then
                    typeDef[tool][listName] = typeDef[tool][listName] or {}
                    table.insert(typeDef[tool][listName], key)
                end
            end
        end
    end

    typeDef.clipboard = typeDef.clipboard or {}
    table.insert(typeDef.clipboard, group)
end

return Reactor
