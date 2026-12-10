local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    - $BlackFire damage shields every tick
    - Enemies with shields within this unit's range gain a stack of $BlackFire
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass
    local replicaId = unit:GetReplicaID()

    maid:Add(unit:BeforeStatusEffectApplied(function(info)
        if info.EffectName ~= "BlackFire" then
            return
        end
        info.DamageShield = true
        return info
    end))

    local newZone = PassiveUtils:CreateZone(unit, {
        Hidden = true
    })
    maid:Add(newZone)

    maid:Add(newZone.Entered:Connect(function(enemy)
        if enemy:GetShield() <= 0 then
            return
        end
        local effect = unit:ApplyStatusEffect(enemy, "BlackFire", { CooldownId = replicaId .. script.Name })
        maid:Add(effect)
    end))
end
