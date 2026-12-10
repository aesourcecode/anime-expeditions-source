local HTTPService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
$Fire applied by this unit can stack infinitely $Fire deals {1}% more damage for each
stack of $Fire on enemies within this unit's range (Capacity: {2}%)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local multiplier = parameters[1] and parameters[1] / 100 or 0.1
    local maxMultiplier = parameters[2] and parameters[2] / 100 or 0.2

    local function getBurnStacks(): number
        local count = 0
        PassiveUtils:CallOnEnemiesInRange(unit, nil, function(enemy)
            count += enemy:GetStatusEffectCount("Fire")
        end)
        return count
    end

    maid:Add(unit:BeforeStatusEffectApplied(function(params)
        if params.EffectName ~= "Fire" then
            return
        end
        params.CooldownId = HTTPService:GenerateGUID(false)
    end))

    maid:Add(unit.StatusEffectApplied:Connect(function(enemy: UnitClass.Enemy, statusEffect: UnitClass.StatusEffect)
        local attackId = statusEffect.AttackId

        statusEffect.Maid:Add(enemy:BeforeDamageTaken(function(damageInfo)
            if damageInfo.DamageType ~= "Fire" then
                return
            end
            if damageInfo.Unit ~= unit then
                return
            end
            if damageInfo.AttackId ~= attackId then
                return
            end

            local baseDamage = damageInfo.Damage or statusEffect:GetTickDamage()
            if not baseDamage or baseDamage <= 0 then
                return
            end

            local stacks = getBurnStacks()
            local multiplier = math.min(stacks * multiplier, maxMultiplier)
            damageInfo.Damage = baseDamage + (baseDamage * multiplier)
        end))

        maid:Add(statusEffect)
    end))
end
