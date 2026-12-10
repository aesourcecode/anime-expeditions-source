local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    If this unit attacks an enemy that currently has $Fire applied:
    - Upgrade $Fire into $AustereFlames and deal an additional {1}% of this unit's damage
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local enemyHits = {}
    local damageMulti = parameters[1] and parameters[1] / 100 or 1

    local replicaId = unit:GetReplicaID()
    local cooldownId = `GabimaruAustereFlamesPassive2{replicaId}`

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local enemy: UnitClass.Enemy = damageInfo.Enemy
        if not enemy or not enemy.Alive then
            return
        end
        if enemyHits[enemy] then
            return
        end
        if enemy:HasCooldown(cooldownId) then
            return
        end
        enemyHits[enemy] = true

        local isReplaced = PassiveUtils:ReplaceStatusEffect(unit, enemy, "Fire", "AustereFlames", {
            Scaling = damageMulti,
            Indentifier = unit:GetReplicaID(),
            CooldownId = cooldownId
        })
    end))

    maid:Add(unit.AttackStopped:Connect(function()
        table.clear(enemyHits)
    end))

    maid:Add(function()
        table.clear(enemyHits)
    end)
end
