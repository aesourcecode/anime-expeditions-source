local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local CidKit = require(script.Parent.CidKit)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Archetype Nuclear: All buffs applied from this passive last {1} seconds and do not stack.
When this unit attacks a $Basic enemy:
- +{2}% Damage When this unit attacks an $Elite:
- +{3}% Critical Chance When this unit attacks a $Boss:
- Counts as attacking a $Basic and an $Elite
- +{4}% Range
- +{5}% Critical Damage
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}

    CidKit.ApplyArchetypeNuclear(unit, maid, "$" .. (parameters.Passive or script.Name), {
        Duration = parameters[1] or 15,
        BasicDamage = parameters[2] and parameters[2] / 100 or 0.1,
        -- Crit stats are in percentage points
        EliteCritChance = parameters[3] or 15,
        BossRange = parameters[4] and parameters[4] / 100 or 0.15,
        BossCritDamage = parameters[5] or 25
    })
end
