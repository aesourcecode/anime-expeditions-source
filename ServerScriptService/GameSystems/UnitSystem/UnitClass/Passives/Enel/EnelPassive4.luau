local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Every {1} seconds:
- Apply $Golden to {2} enemies in range $Golden will:
- Stun an enemy for {3} seconds
- Increase chain lightning hits from $Electricity to an additional {4} enemies
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local interval = parameters[1] or 1
    local targetCount = parameters[2] or 1
    local stunDuration = parameters[3] or 1
    local chainBonus = parameters[4] or 0

    local newTimer = unit:GetTimer(script.Name, {
        Interval = interval,
        FillGradient = "Gold",
        Passive = parameters.Passive
    })
    maid:Add(newTimer)

    maid:Add(newTimer.Ticked:Connect(function()
        local enemies = PassiveUtils:GetEnemiesInRange(unit, {
            MaxEnemies = targetCount
        })

        for _, enemy in enemies do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end

            unit:ApplyStatusEffect(enemy, "Golden", {
                ChainBonus = chainBonus
            })
            unit:ApplyStatusEffect(enemy, "Stun", {
                Duration = stunDuration
            })
        end
    end))
end
