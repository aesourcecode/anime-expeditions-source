local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)

--[[
    On activation:
    - Select position in this unit's range for $EnelCloud to target
]]

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    if not unit.SetCloudTarget then
        return `Unable to use ability right now!`
    end

    if unit.CloudTargetCFrame then
        unit.SetCloudTarget(nil)
        return `Selected position reset!`
    end

    local originalDuration = cooldown:GetDuration()
    cooldown:SetDuration(999_999)

    local targetCFrame

    if not parameters.AutoUsed then
        targetCFrame = AbilityUtils:FreePlacement({
            Ability = parameters.Ability,
            UnitClass = unit,
            RestrictRange = true,
            Maid = abilityMaid
        })
    end

    if not targetCFrame then
        cooldown:Destroy()
        unit.SetCloudTarget(nil)
        return
    end

    cooldown:ResetStartTime()
    cooldown:SetDuration(originalDuration)
    unit.SetCloudTarget(targetCFrame)
end

return Ability
