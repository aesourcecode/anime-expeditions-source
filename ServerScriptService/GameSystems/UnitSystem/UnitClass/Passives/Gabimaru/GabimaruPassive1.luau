local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Any $Fire that stops ticking within this unit's range will reignite to $AustereFlames dealing {1}x damage
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass
    local damageMulti = parameters[1] and parameters[1] / 100 or 1

    local replicaId = unit:GetReplicaID()
    local cooldownId = `GabimaruAustereFlamesPassive1{replicaId}`

    local newZone = PassiveUtils:CreateZone(unit, {
        Name = "Radial Flames",
        Hidden = true
    })
    maid:Add(newZone)

    local connections = {}
    newZone.Entered:Connect(function(enemy: UnitClass.Enemy)
        local connection = enemy.StatusEffectRemoved:Connect(function(
            statusEffect: UnitClass.StatusEffect,
            effectName,
            effectCount
        )
            if effectName ~= "Fire" then
                return
            end
            if statusEffect.Identifier == unit:GetReplicaID() then
                return
            end
            if statusEffect.ForceRemoved then
                return
            end

            unit:ApplyStatusEffect(enemy, "AustereFlames", {
                Scaling = damageMulti,
                CooldownId = cooldownId
            })
        end)
        connections[enemy] = connection
    end)

    newZone.Exited:Connect(function(enemy: UnitClass.Enemy)
        if connections[enemy] then
            connections[enemy]:Disconnect()
            connections[enemy] = nil
        end
    end)

    maid:Add(connections)
end
