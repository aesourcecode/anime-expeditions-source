local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    While an enemy is in $Illusion state:
    - Store all damage taken from this unit

    When $Illusion expires:
    - $Stun the enemy for {1} seconds
    - Deal stored damage at {2}% effectiveness in {3} studs around target enemy
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local effectiveness = parameters[1] and parameters[1] / 100 or 0.1
    local splashRange = parameters[2] or 5

    local function dealSplashDamage(enemyCFrame: CFrame, storedDamage: number)
        local enemies = unit:GetEnemiesInRange(splashRange, enemyCFrame)
        if not enemies or not next(enemies) then
            return
        end

        local damageParams: Types.DamageInfo = {
            Damage = storedDamage * effectiveness,
            AttackType = "Extra"
        }
        for _, enemy in enemies do
            unit:DamageEnemy(enemy, damageParams)
        end
    end

    local function connectEnemy(enemy: UnitClass.Enemy, effect: UnitClass.StatusEffect)
        local illusionMaid = Maid.new()
        local storedDamage = 0

        -- Connect maids
        maid:Add(illusionMaid)
        unit.Maid:Add(illusionMaid)
        enemy.Maid:Add(illusionMaid)

        -- Store taken damage
        illusionMaid:Add(enemy.Damaged:Connect(function(damageInfo, takenDamageInfo)
            if not takenDamageInfo.TakenDamage or takenDamageInfo.TakenDamage <= 0 then
                return
            end
            if damageInfo.Unit ~= unit then
                return
            end
            if damageInfo.AttackType == "Extra" then
                return
            end
            storedDamage += takenDamageInfo.TakenDamage or 0
        end))

        -- On effect destroyed
        illusionMaid:Add(effect.Destroyed:Once(function()
            illusionMaid:Destroy()
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end

            local enemyCFrame = enemy:GetCFrame()
            if not enemyCFrame then
                return
            end
            if storedDamage <= 0 then
                return
            end
            dealSplashDamage(enemyCFrame, storedDamage)
        end))
    end

    maid:Add(unit.StatusEffectApplied:Connect(function(enemy, effect)
        if effect.EffectName ~= "Illusion" then
            return
        end
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        connectEnemy(enemy, effect)
    end))
end
