local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Every {1} attacks:

- Apply all $RoyalSuit effects at double efficiency
- Does not advance the $RoyalSuit rotation

Each time this effect activates:

- Increase this unit's $Burn damage by {2}% (Capacity: {3}%)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local attacksToActivate = parameters[1] or 4
    local burnDamageIncrease = parameters[2] and parameters[2] / 100 or 0.1
    local burnDamageCapacity = parameters[3] and parameters[3] / 100 or 1
    local currentBurnDamageIncrease = 0
    local lastProcAttackCount = 0

    local replica = unit.Replica
    replica:Set({ "JokerBurnDamageBonus" }, nil)
    maid:Add(function()
        if replica:IsActive() then
            replica:Set({ "JokerBurnDamageBonus" }, nil)
        end
    end)

    local newCounter = unit:GetCounter(script.Name, {
        DisplayName = "Attacks",
        MaxValue = attacksToActivate,
        FillGradient = "Red",
        Passive = parameters.Passive
    })
    maid:Add(newCounter)

    local function isBurnDot(effectName: string, effectParams: {})
        local effectInfo = Information.StatusEffects.Effects[effectName]
        if not effectInfo then
            return false
        end
        if effectName ~= "Fire" and not Information.StatusEffects:HasTag(effectName, "Burn") then
            return false
        end

        local scaling = effectParams.Scaling or effectInfo.Scaling or 0
        local ticks = effectParams.Ticks or effectInfo.Ticks or 0
        return scaling > 0 and ticks > 0
    end

    maid:Add(unit:BeforeStatusEffectApplied(function(effectParams)
        if currentBurnDamageIncrease <= 0 then
            return
        end
        if not isBurnDot(effectParams.EffectName, effectParams) then
            return
        end
        if not effectParams.Damage or effectParams.Damage <= 0 then
            return
        end

        effectParams.Damage += effectParams.Damage * currentBurnDamageIncrease
    end))

    maid:Add(unit.AttackStarted:Connect(function(attackName, attackType)
        if attackType ~= "Default" then
            return
        end
        newCounter:Add(1)
    end :: UnitClass.AttackListener))

    maid:Add(unit.AttackEnded:Connect(function(attackName, attackType)
        if attackType ~= "Default" then
            return
        end
        if newCounter:GetValue() >= newCounter:GetMaxValue() then
            newCounter:Empty()
        end
    end :: UnitClass.AttackListener))

    maid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo, attackCount)
        if newCounter:GetValue() < newCounter:GetMaxValue() then
            return
        end

        if lastProcAttackCount ~= attackCount then
            lastProcAttackCount = attackCount
            local previousIncrease = currentBurnDamageIncrease
            currentBurnDamageIncrease = math.min(currentBurnDamageIncrease + burnDamageIncrease, burnDamageCapacity)
            if currentBurnDamageIncrease ~= previousIncrease then
                replica:Set({ "JokerBurnDamageBonus" }, currentBurnDamageIncrease)
            end
        end

        unit:GetSignal("ApplyRoyalSuitEffects"):Fire(damageInfo.Enemy, 4, 2)
    end))
end
