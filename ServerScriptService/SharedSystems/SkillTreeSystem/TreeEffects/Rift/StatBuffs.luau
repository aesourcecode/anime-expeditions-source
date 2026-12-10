--[[

StatBuffs

The Rift stat nodes. Each one is a permanent buff on the player's units for the whole
game, element ones only go on units of that element.

--]]

const SkillTrees = require("@game/ReplicatedStorage/Shared/Information/SkillTrees")
const UnitBuffs = require("../UnitBuffs")

type StatNode = {
    Stat: string,
    Type: "Add" | "Multiply",
    Lowers: boolean?, -- SPA goes down
    Element: string?
}

-- Node -> the stat it buffs. Add stats take the percent as is, Multiply ones as a
-- fraction
const STAT_NODES: { [string]: StatNode } = table.freeze({
    UnitDamage = { Stat = "Damage", Type = "Multiply" },
    CritChance = { Stat = "CritChance", Type = "Add" },
    DotDamage = { Stat = "DoTDamage", Type = "Add" },
    UnitSpa = { Stat = "SPA", Type = "Multiply", Lowers = true },
    GaleDamage = { Stat = "Gale", Type = "Add", Element = "Gale" },
    TerraDamage = { Stat = "Terra", Type = "Add", Element = "Terra" },
    FlameDamage = { Stat = "Flame", Type = "Add", Element = "Flame" },
    HydroDamage = { Stat = "Hydro", Type = "Add", Element = "Hydro" },
    LightDamage = { Stat = "Light", Type = "Add", Element = "Light" },
    DarkDamage = { Stat = "Dark", Type = "Add", Element = "Dark" }
})

const StatBuffs = {}

StatBuffs.NODES = STAT_NODES

-- Buff value for a percent from the tree config
function StatBuffs.toBuffValue(statNode: StatNode, percent: number): number
    const value = if statNode.Type == "Multiply" then percent / 100 else percent
    return if statNode.Lowers then -value else value
end

-- NodeEffect, shared by every stat node
function StatBuffs.apply(self: any, nodeId: string, values: SkillTrees.Values)
    const statNode = STAT_NODES[nodeId]
    assert(statNode, `{nodeId} isn't a stat node`)
    assert(type(values.Percent) == "number", `{nodeId} needs a Percent value`)

    const params = {
        Stat = statNode.Stat,
        Type = statNode.Type,
        Value = StatBuffs.toBuffValue(statNode, values.Percent),
        StackId = `SkillTree{nodeId}`,
        HideIndicator = true
    }
    UnitBuffs.eachOwnedUnit(self.Game, self.Player, self.Maid, function(unit: any)
        if statNode.Element and unit:GetElement() ~= statNode.Element then
            return
        end
        UnitBuffs.give(unit, params, self.Maid)
    end)
end

return table.freeze(StatBuffs)
