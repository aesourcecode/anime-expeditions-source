local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local StarrkKit = require(script.Parent.StarrkKit)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
On the 5th $Attack of $StarrkPassive1 and for that attack only:
- Increase AOE Size by +{1}%
- Increase Damage by +{2}%
- This attack has infinite range.
]]

-- Only registers the bonuses: $StarrkPassive1 (5th attack) and $StarrkAbility1 read them
-- from StarrkKit
return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local aoeIncrease = parameters[1] and parameters[1] / 100 or 0.5
    local damageIncrease = parameters[2] and parameters[2] / 100 or 0.75

    maid:Add(unit:AddModifier(StarrkKit.Modifiers.FinisherAOE, aoeIncrease))
    maid:Add(unit:AddModifier(StarrkKit.Modifiers.FinisherDamage, damageIncrease))
    maid:Add(unit:AddModifier(StarrkKit.Modifiers.FinisherInfiniteRange, 1))
end
