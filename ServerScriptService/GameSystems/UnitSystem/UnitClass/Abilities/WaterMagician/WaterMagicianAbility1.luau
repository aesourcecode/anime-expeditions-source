local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

local Ability = {}
--[[
On activation:
- Select a point on the path to spawn an $IceTrap (Capacity: {1} traps)
- $IceTrap has {2}% of this unit's current damage

Once placed:
- $IceTrap will gain {3}% HP per second (Capacity: {4}%)
]]

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local trapCapacity = parameters[1] or 1
    local damageMulti = parameters[2] and parameters[2] / 100 or 1
    local regenMulti = parameters[3] and parameters[3] / 100 or 0.05
    local healthCapMulti = parameters[4] and parameters[4] / 100 or 2

    local activeTraps = unit.WaterMagicianTraps
    if not activeTraps then
        activeTraps = {}
        unit.WaterMagicianTraps = activeTraps
    end

    if #activeTraps >= trapCapacity then
        return `Max Ice Traps placed!`
    end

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

    local trapDamage = unit:GetDamage() * damageMulti
    local summonInfo = {
        Name = "Ice Trap",
        ModelName = "IceTrap",
        DeadEffect = "EmitIce",

        Damage = trapDamage,
        Health = trapDamage,
        MaxHealth = trapDamage * healthCapMulti,

        BypassPause = true,
        Speed = 0,
        Summoner = unit.ID,
        Owner = owner,
        ForcedCFrame = newCFrame * CFrame.new(0, 1, 0)
    }

    local newSummon = gameClass:SpawnSummon(summonInfo, owner)
    if not newSummon then
        cooldown:Destroy()
        return `Start the game before using an ability!`
    end
    table.insert(activeTraps, newSummon)
    unit.Maid:Add(newSummon)

    newSummon.Maid:Add(function()
        local index = table.find(activeTraps, newSummon)
        if index then
            table.remove(activeTraps, index)
        end
    end)

    newSummon.Maid:Add(PassiveUtils:RunInterval(unit, 1, function()
        if not newSummon.Alive then
            return
        end
        local newHealth = math.min(newSummon:GetHealth() + (trapDamage * regenMulti), newSummon:GetMaxHealth())
        newSummon:SetHealth(newHealth)
    end, unit.MatchTimeManager))
end

return Ability
