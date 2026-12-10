local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Once per game, Flame Emperor may summon a $SaboSummon on any path:
    - Enemies that pass through are inflicted with $Fire
    - This wall cannot be repositioned or recast
]]

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, abilityCooldown)
    local owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local _gameId = unit:GetGameID()
    local _mapId = unit:GetMapID()

    local _origin = unit:GetCFrame()
    local _unitRange = unit:GetStat("Range")

    local newCFrame = AbilityUtils:PathPlacement({
        Ability = parameters.Ability,
        UnitClass = unit,
        RestrictRange = false,
        Maid = abilityMaid
    })

    if not newCFrame then
        abilityCooldown:Destroy()
        return `Placement Canceled!`
    end

    local summonInfo = {
        Name = "Fire Wall",
        ModelName = "FireWall",

        Damage = 0,
        Health = math.huge,

        BypassPause = true,
        Speed = 0,
        Summoner = unit.ID,
        Owner = owner,
        ForcedCFrame = newCFrame
    }

    local newSummon = gameClass:SpawnSummon(summonInfo, owner)
    if not newSummon then
        abilityCooldown:Destroy()
        return `Start the game before using an ability!`
    end

    abilityMaid:Add(newSummon.Touched:Connect(function(enemy)
        unit:ApplyStatusEffect(enemy, "Fire", {
            IgnoreCooldown = true
        })
    end))

    unit.Maid:Add(newSummon)
    abilityMaid:Add(newSummon)
    abilityMaid:Add(abilityCooldown)
end

return Ability
