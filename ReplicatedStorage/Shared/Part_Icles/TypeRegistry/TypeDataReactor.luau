--[[
    TypeDataReactor  -  Reactor type definition: a transformed Model or Part whose parts are
    pieces that Forces push (runtime in Modules/Part/Reactor/). Merged into TypeData.Types at
    the bottom of TypeData.luau (TypeDataCameraShake pattern).
    A Reactor has no RenderTemplate and emits nothing: its parts stay as they were built, and a
    play moves unsaved stand-ins of them.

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
-- names: GetDataRig.readReacting reads them with the Reactor's reader. Collapse is left
-- out, since every piece of an emitted copy is let go, and so is Scatter, which fills a
-- standing Reactor.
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
-- A copy is never a ground, so the pattern that is cracked ground is not offered for one.
Reactor.PARTICLE_PATTERNS = { "Even", "Around hit" }

Reactor.ReactorProperties = {
    -- Shown as "Resistance" and "Resistance Randomness" (BuildPropertiesReactor,
    -- ToolPanels.DISPLAY_NAMES). The throw, in studs, a piece shrugs off: a Force that
    -- would move it no farther leaves it standing.
    Hold = { type = "number", default = 0, nonNegative = true },
    -- How much Hold differs from piece to piece, 0 to 1: at 0.3 a piece holds 0.7 to 1.3
    -- of it, so a wall gives way unevenly.
    HoldSpread = { type = "number", default = 0.3, nonNegative = true },
    -- None: every part moves whole. Blocks: every part is cut into about Pieces blocks,
    -- as near to cubes as the count allows (Reactor/Dice): a plain block-shaped Part by
    -- arithmetic, any other shape by the engine. Shards: every part is cut by the engine
    -- into about Pieces real fragments (Reactor/Shards). The engine cuts what draws its
    -- own shape (a Part, a wedge, a mesh, a union); a Part carrying a mesh and a truss
    -- still move whole.
    Break = { type = "string", default = "None" },
    -- Blocks or shards a part breaks into, each part on its own; at most
    -- Reactor/Sites.MAX, and fewer for a very small part.
    Pieces = { type = "number", default = 50, nonNegative = true },
    -- Even: shards of about one size, cut ahead so the first Force is answered at once.
    -- Around hit: small where the first Force is and large away from it; the cut can only
    -- be made when that Force arrives, so the Reactor answers it a few frames late.
    -- Cracks: cracked ground around the first Force, as far as its Range: a crust of
    -- pieces in rings over a base that never moves. The crater's pieces are thrown, or
    -- sunk and tipped when they hold; around it the ground is heaved, and hairline cracks
    -- run on from there.
    ShardPattern = { type = "string", default = "Even" },
    -- A piece left standing with nothing under or beside it that still reaches the ground
    -- is let go and falls (Reactor/Support). One that floats from the start is never made
    -- to fall.
    Collapse = { type = "boolean", default = true },
    -- Forces whose Group is empty or equal to this reach the Reactor.
    Group = { type = "string", default = "" },

    -- Rolled once per piece when it is first pushed; the Rocks names and meanings.
    Gravity = { type = "NumberRange", default = NumberRange.new(196.2) },
    Bounciness = { type = "NumberRange", default = NumberRange.new(0.3, 0.5), nonNegative = true },
    Friction = { type = "NumberRange", default = NumberRange.new(0.5, 0.7), nonNegative = true },
    TumbleSpeed = { type = "NumberRange", default = NumberRange.new(90, 360) },
    -- Seconds a piece may stay in the air. Its path looks for ground that long, so a
    -- piece thrown high or dropped from a height comes down and lands; one still in the
    -- air after it (nothing under it, or thrown off the map) is taken away. Never less
    -- than a second.
    MaxAirTime = { type = "number", default = 15, nonNegative = true },

    -- Once every piece has come to rest: Stay where they lie, Fade (sink away) or Return
    -- (the flight played backwards).
    After = { type = "string", default = "Stay" },
    -- Seconds between the last piece resting and the Fade or Return.
    AfterDelay = { type = "number", default = 2, nonNegative = true },
    -- Seconds the Fade or the Return takes.
    AfterTime = { type = "number", default = 1.5, nonNegative = true },

    -- The Scatter section's recipe (plugin: Modules/Scatter). The runtime does not read
    -- these; what Fill places are ordinary parts in the Reactor's "Scattered" folder.
    ScatterCount = { type = "number", default = 40, nonNegative = true },
    -- The clear ground between two placed pieces, in studs; 0 lets them touch.
    ScatterSpacing = { type = "number", default = 1, nonNegative = true },
    -- Upright: each piece is turned about the vertical only. Any way: turned freely.
    ScatterTurn = { type = "string", default = "Upright" },
    -- Each piece's size, as a share of the source's own.
    ScatterSize = { type = "NumberRange", default = NumberRange.new(0.8, 1.2), nonNegative = true },
    -- The same Seed places the same field.
    ScatterSeed = { type = "number", default = 1 },
    -- The outline the pieces are kept to: the Region's box, the circle that fits it, or
    -- the Region part's own shape. Hollow is the share of a Circle's radius left empty in
    -- the middle.
    ScatterShape = { type = "string", default = "Box" },
    ScatterHollow = { type = "number", default = 0, nonNegative = true },

    -- The most pieces of this Reactor that may be out of place at once.
    MaxPieces = { type = "number", default = 800, nonNegative = true }
}

Reactor.Types = {
    Reactor = {
        -- IsReactor is stamped by Actions.TransformSelectionAsReactor BEFORE Transform;
        -- the config-child requirement keeps this disjoint from the Part and Model
        -- classChecks, which exclude IsReactor, during the transform window.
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

-- Gives a part-icle type the switch, Reacts, and PARTICLE_KEYS with the Reactor's own
-- definitions. Each is optional (TypeData.luau): absent until it is set, its absence its
-- default, so an item without them has nothing to Fix. Resize and Retime treat them as a
-- Reactor's; the clipboard group is borrowed (PropertyCatalog.merge), so each stays in
-- the category the Reactor, a Force or Rocks gave it.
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
