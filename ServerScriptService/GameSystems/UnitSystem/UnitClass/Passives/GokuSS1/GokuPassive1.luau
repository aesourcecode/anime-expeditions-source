local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    After {1} non $CriticalAttacks:
    - The next attack is guaranteed to be a $CriticalAttack
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local attackInterval = parameters[1] or 3

    local newCounter = unit:GetCounter(script.Name, {
        DisplayName = "Attacks",
        MaxValue = attackInterval,
        FillGradient = "Orange",
        Passive = parameters.Passive
    })
    maid:Add(newCounter)

    maid:Add(unit:BeforeAttackStarted(function(damageInfo)
        if not damageInfo.IsCrit then
            newCounter:Add(1)
        end

        if newCounter:IsMaxed() then
            damageInfo.IsCrit = true
            newCounter:Empty()
        end
    end))
end
