local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    On applying $TrunksMark during $TrunksTransformation:
    - All $FollowUpAttacks from this unit will critically strike and deal {1}% increased critical damage
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local critDmgIncrease = parameters[1] and parameters[1] / 100 or 0.5

    local function isTransformed(): boolean
        return unit.Replica.Data.Transformation ~= nil
    end

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        if not damageInfo.Damage or damageInfo.AttackType ~= "FollowUp" or not isTransformed() then
            return
        end

        if not damageInfo.IsCrit then
            damageInfo.Damage = unit:GetCritDamage(damageInfo.Damage)
            damageInfo.IsCrit = true
        end

        damageInfo.Damage *= 1 + critDmgIncrease
    end))
end
