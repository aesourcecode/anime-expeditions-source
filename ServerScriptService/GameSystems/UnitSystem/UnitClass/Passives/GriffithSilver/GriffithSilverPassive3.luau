local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit has a $GriffithSilverMeter, starting at 0.

Every {1} $Kills (from any source) (Capacity: {5}):
- Increase $GriffithSilverMeter by {2}

Everytime $GriffithSilverMeter increases:
- The next enemy $Kill will drop {3}% more yen

Every stack of $GriffithSilverMeter will:
- Increase the dropped yen by {4}% This meter does not reset unless this unit is sold.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local killsRequired = parameters[1] or 5
    local meterGain = parameters[2] or 1
    local baseYenIncrease = parameters[3] or 10
    local yenIncreasePerStack = parameters[4] or 1
    local meterCap = parameters[5] or 100
    local gameClass = unit.GameClass
    local killCount = 0
    local bonusReady = false

    if not gameClass then
        return
    end

    local meter = unit:GetMeter("GriffithSilverMeter", {
        DisplayName = "Ambition Meter",
        MaxValue = meterCap,
        Passive = parameters.Passive
    })
    maid:Add(meter)

    local registry = gameClass.GriffithSilverP3Registry
    if not registry then
        registry = { Instances = {} }
        gameClass.GriffithSilverP3Registry = registry
    end

    local instance = {
        IsReady = function()
            return bonusReady
        end,
        GetBonusPercent = function()
            return baseYenIncrease + (meter:GetValue() * yenIncreasePerStack)
        end,
        Consume = function()
            bonusReady = false
        end
    }

    registry.Instances[unit] = instance
    maid:Add(function()
        registry.Instances[unit] = nil
    end)

    local function giveBonusYen(enemy, bonusPercent)
        local bonusYen = gameClass:GetEnemyKillIncome(enemy) * (bonusPercent / 100)

        if bonusYen <= 0 then
            return
        end

        for _, gamePlayer in gameClass.GamePlayers do
            gamePlayer:AddYen(bonusYen)
        end
    end

    maid:Add(gameClass.EnemyKilled:Connect(function(_player, enemy)
        if registry.ClaimedEnemy ~= enemy then
            registry.ClaimedEnemy = enemy

            local bestInstance, bestBonus
            for _, otherInstance in registry.Instances do
                if not otherInstance.IsReady() then
                    continue
                end

                local bonus = otherInstance.GetBonusPercent()
                if not bestBonus or bonus > bestBonus then
                    bestBonus = bonus
                    bestInstance = otherInstance
                end
            end

            if bestInstance then
                bestInstance.Consume()
                giveBonusYen(enemy, bestBonus)
            end
        end

        killCount += 1
        if killCount < killsRequired then
            return
        end

        killCount = 0

        local oldValue = meter:GetValue()
        meter:Add(meterGain)

        if meter:GetValue() > oldValue then
            bonusReady = true
        end
    end))
end
