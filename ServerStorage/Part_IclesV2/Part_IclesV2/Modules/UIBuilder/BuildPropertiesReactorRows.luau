--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    BuildPropertiesReactorRows  -  the Reactor's row definitions, for the two sections that show them.
      sections()     the groups of the Reactors type section (BuildPropertiesReactor)
      forPartIcle()  a mesh part-icle's Reactor group: the Reacts toggle and the rows an emitted copy uses
    Fresh tables at every call. Row keys are TypeDataReactor's property names; a part-icle's keys are
    TypeDataReactor.PARTICLE_KEYS. Wired by PropertyInputsReactor, filled by PopulateReactor.
]]

local Rows = {}

-- Not for an emitted copy: its pieces are all let go, so nothing collapses; Scatter fills
-- a standing Reactor; "Cracks" is cracked ground. A mesh's Hit Filter is its Events row,
-- which its pieces read.
local NOT_FOR_PARTICLE = { Collapse = true, HitFilter = true }
local NOT_FOR_PARTICLE_SECTION = "Scatter"
local NOT_FOR_PARTICLE_PATTERN = "Cracks"

-- Options: After, Break, Pattern and Shape are TypeDataReactor.AFTER, BREAK,
-- SHARD_PATTERNS and SCATTER_SHAPES. PopulateReactor hides the time rows while After is
-- Stay and shows Pieces for Blocks and Shards, Pattern for Shards, Hollow for a Circle.
-- Scatter's pickers write ObjectValues on the Reactor; PropertyInputsReactor wires its
-- buttons. Resistance rows show the config's Hold and HoldSpread.
function Rows.sections()
    return {
        {
            name = "Response",
            rows = {
                { key = "Hold", label = "Resistance", type = "input", default = "0" },
                {
                    key = "HoldSpread",
                    label = "Resistance Randomness",
                    classicLabel = "Resist. Random",
                    type = "input",
                    default = "0.3"
                },
                { key = "Group", label = "Group", type = "input", default = "", placeholder = "none" },
                { key = "MaxPieces", label = "Max Pieces", type = "input", default = "800" }
            }
        },
        {
            name = "Break",
            rows = {
                {
                    key = "Break",
                    label = "Break",
                    type = "dropdown",
                    options = { "None", "Blocks", "Shards" },
                    default = "None"
                },
                { key = "Pieces", label = "Pieces", type = "input", default = "50", placeholder = "per part" },
                {
                    key = "ShardPattern",
                    label = "Pattern",
                    type = "dropdown",
                    options = { "Even", "Around hit", "Cracks" },
                    default = "Even"
                },
                { key = "Collapse", label = "Collapse", type = "toggle" }
            }
        },
        {
            name = "Motion",
            rows = {
                {
                    key = "Gravity",
                    label = "Gravity",
                    type = "input",
                    default = "196.2, 196.2",
                    placeholder = "min, max"
                },
                {
                    key = "Bounciness",
                    label = "Bounciness",
                    type = "input",
                    default = "0.3, 0.5",
                    placeholder = "min, max"
                },
                {
                    key = "Friction",
                    label = "Friction",
                    type = "input",
                    default = "0.5, 0.7",
                    placeholder = "min, max"
                },
                {
                    key = "TumbleSpeed",
                    label = "Tumble Speed",
                    type = "input",
                    default = "90, 360",
                    placeholder = "min, max"
                },
                { key = "MaxAirTime", label = "Max Air Time", type = "input", default = "15", placeholder = "seconds" }
            }
        },
        {
            name = "After",
            rows = {
                {
                    key = "After",
                    label = "After",
                    type = "dropdown",
                    options = { "Stay", "Fade", "Return" },
                    default = "Stay"
                },
                { key = "AfterDelay", label = "Delay", type = "input", default = "2" },
                { key = "AfterTime", label = "Time", type = "input", default = "1.5" }
            }
        },
        {
            name = "Scatter",
            collapsed = true,
            rows = {
                {
                    key = "ScatterSource",
                    label = "Pieces",
                    type = "path",
                    config = { kind = "instance-picker", objectValue = "ScatterSource", acceptAnyInstance = true }
                },
                {
                    key = "ScatterRegion",
                    label = "Region",
                    type = "path",
                    config = { kind = "instance-picker", objectValue = "ScatterRegion", validate = "BasePart" }
                },
                {
                    key = "ScatterShape",
                    label = "Shape",
                    type = "dropdown",
                    options = { "Box", "Circle", "Region shape" },
                    default = "Box"
                },
                { key = "ScatterHollow", label = "Hollow", type = "input", default = "0", placeholder = "0 to 0.95" },
                { key = "ScatterCount", label = "Count", type = "input", default = "40" },
                { key = "ScatterSpacing", label = "Spacing", type = "input", default = "1" },
                {
                    key = "ScatterTurn",
                    label = "Turn",
                    type = "dropdown",
                    options = { "Upright", "Any way" },
                    default = "Upright"
                },
                { key = "ScatterSize", label = "Size", type = "input", default = "0.8, 1.2", placeholder = "min, max" },
                { key = "ScatterSeed", label = "Seed", type = "input", default = "1" },
                {
                    key = "ScatterActions",
                    label = "Place",
                    type = "buttons",
                    buttons = { { key = "Fill", text = "Fill" }, { key = "Clear", text = "Clear" } }
                }
            }
        },
        -- What the pieces' rays meet: the Hit Filter Rocks and OnHit use.
        {
            name = "Advanced",
            collapsed = true,
            rows = {
                { key = "HitFilter", label = "Hit Filter", type = "hit_filter" }
            }
        }
    }
end

-- One folded group, "Reactor": the switch, then the rows above in order, shown while it
-- is on. GetDataRig.readReacting reads the config's Reacts.
function Rows.forPartIcle()
    local rows = {}
    for _, section in ipairs(Rows.sections()) do
        if section.name ~= NOT_FOR_PARTICLE_SECTION then
            for _, row in ipairs(section.rows) do
                if not NOT_FOR_PARTICLE[row.key] then
                    local cracks = row.options and table.find(row.options, NOT_FOR_PARTICLE_PATTERN)
                    if row.key == "ShardPattern" and cracks then
                        table.remove(row.options, cracks)
                    end
                    table.insert(rows, row)
                end
            end
        end
    end
    return {
        name = "Reactor",
        collapsed = true,
        rows = {
            { key = "Reacts", label = "React to Forces", type = "toggle_group", children = rows }
        }
    }
end

return Rows
