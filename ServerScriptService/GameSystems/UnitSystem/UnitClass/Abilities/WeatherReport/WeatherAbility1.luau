local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)

local Ability = {}

--[[
Select a position within this unit's range to summon $WeatherAbility1 Enemies within
$WeatherAbility1 will:
- Take damage equal to {1}% of this unit's damage every {2} seconds
]]

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damageMulti = parameters[1] and parameters[1] / 100 or 0.5
    local damageInterval = parameters[2] or 1

    local newCFrame = nil
    local originalDuration = cooldown:GetDuration()
    cooldown:SetDuration(999_999)

    if parameters.AutoUsed then
        newCFrame = unit:GetAttribute("PreviousAbilityCFrame")
            or AbilityUtils:PathPlacement({
                Ability = parameters.Ability,
                UnitClass = unit,
                RestrictRange = true,
                Maid = abilityMaid
            })
        unit:SetAttribute("PreviousAbilityCFrame", newCFrame)
    else
        newCFrame = AbilityUtils:PathPlacement({
            Ability = parameters.Ability,
            UnitClass = unit,
            RestrictRange = true,
            Maid = abilityMaid
        })
        unit:SetAttribute("PreviousAbilityCFrame", newCFrame)
    end

    if not newCFrame and parameters.AutoUsed then
        local gamePlayerClass = unit:GetOwnerGamePlayerClass()
        if not gamePlayerClass then
            return
        end

        local gameUnitId = unit:GetReplicaID()
        gamePlayerClass:ToggleAutoAbility(gameUnitId, script.Name, false)
    end

    if not newCFrame then
        cooldown:Destroy()
        return `Placement Canceled!`
    end

    cooldown:ResetStartTime()
    cooldown:SetDuration(originalDuration)

    unit:SetAttribute("WeatherCloudCFrame", newCFrame)
    unit:GetSignal("WeatherCloudPlaced"):Fire(newCFrame, damageMulti, damageInterval)
end

return Ability
