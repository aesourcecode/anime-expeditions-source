local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local DotTag = "GohanPassive2Refreshed_"

--[[
    If the attacked enemy has $StatusEffects applied:
    - Deal {1}% more damage per stack of each $StatusEffect

    If $StatusEffect is a DoT:
    - Refresh its duration
    - Change its source to $Gohan
    - Can only trigger once per DoT type per enemy

]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local dmgPerStack = parameters[1] and parameters[1] / 100 or 0.1
    local capacity = parameters[2] and parameters[2] / 100 or 0.2

    -- Increase damage per stacks

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local attackType = damageInfo.AttackType or "Default"
        if attackType ~= "Default" then
            return
        end

        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        local totalStacks = 0

        for effName, count in enemy.Replica.Data.StatusEffects do
            totalStacks += count
        end

        damageInfo.Damage *= (1 + math.min(totalStacks * dmgPerStack, capacity))
    end))

    maid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo)
        local enemy: UnitClass.Enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        local toDestroy = {}
        local queuedEffectNames = {}

        for _, statusEffect in enemy.StatusEffects do
            local effectName = statusEffect.EffectName

            if not Information.StatusEffects:HasTag(statusEffect.EffectName, "Damage") then
                continue
            end
            if not statusEffect.Damage or statusEffect.Damage <= 0 then
                continue
            end
            if enemy:GetAttribute(DotTag .. effectName) then
                continue
            end

            if queuedEffectNames[effectName] then
                continue
            end
            if statusEffect.Unit == unit then
                continue
            end

            queuedEffectNames[effectName] = true
            table.insert(toDestroy, statusEffect)
        end

        for _, statusEffect in toDestroy do
            local index = table.find(enemy.StatusEffects, statusEffect)
            if not index then
                continue
            end

            local effectName = statusEffect.EffectName
            local originalParameters = TableUtils.Copy(statusEffect.Parameters or {})
            enemy.StatusEffects[index]:ResetCooldown()
            enemy.StatusEffects[index]:Destroy()

            originalParameters.EffectName = effectName
            originalParameters.Source = unit.ID
            originalParameters.Unit = unit
            originalParameters.IgnoreCooldown = true
            originalParameters.IgnoreApplyCount = true
            originalParameters.DamageShield = false

            local newEffect = unit:ApplyStatusEffect(enemy, effectName, originalParameters)
            if not newEffect then
                continue
            end
            enemy:SetAttribute(DotTag .. effectName, true)
        end

        table.clear(toDestroy)
        table.clear(queuedEffectNames)
    end))
end
