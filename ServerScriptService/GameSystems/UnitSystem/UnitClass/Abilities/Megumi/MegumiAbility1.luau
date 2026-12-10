local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

local Ability = {}

--[[
"On activation:
- Transform the whole map into $ShadowRealm

$ShadowRealm will:
- $ShadowRewind all enemies in range for {1}% of this unit's range
- Apply {2}% Damage $Buff to all $Magical units for {3} seconds $ShadowRewind can be
  applied to an enemy a maximum of {4} times."
]]

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local rangeMulti = parameters[1] and parameters[1] / 100 or 0.1
    local buffMultiplier = parameters[2] and parameters[2] / 100 or 0.1
    local buffDuration = parameters[3] or 3
    local rewindCap = parameters[4] or 3

    -- Rewind
    local range = unit:GetStat("Range")
    local rewindSpeed = Information.StatusEffects.Effects.ShadowRewind
            and Information.StatusEffects.Effects.ShadowRewind.RewindSpeed
        or 3
    local rewindDuration = (range * rangeMulti) / rewindSpeed

    for _, enemy in PassiveUtils:GetEnemiesInRange(unit) do
        unit:ApplyStatusEffect(enemy, "ShadowRewind", { Duration = rewindDuration, ApplyCap = rewindCap })
    end

    -- Buff
    for _, otherUnit in PassiveUtils:GetUnitsInRange(unit, { Range = 99_999 }) do
        if otherUnit == unit then
            continue
        end
        if otherUnit:GetArchetype() ~= "Magical" then
            continue
        end

        abilityMaid:Add(unit:ApplyBuff(otherUnit, {
            Value = buffMultiplier,
            Duration = buffDuration,
            Stat = "Damage",
            Type = "Multiply",
            SourceText = "$" .. script.Name,
            RequiredArchetype = "Magical"
        }))
    end

    -- Map Swap
    local gameClass = unit.GameClass or {}
    local mapClass = gameClass.MapClass

    if mapClass then
        abilityMaid:Add(task.spawn(function()
            local pivot = unit:GetCFrame()
            unit:CastVFX({ SkillName = "Domain", AlwaysPlay = true })

            unit.TimeManager:wait(1)
            mapClass:SetDomainData({ Name = "MegumiDomain", CFrame = pivot, Duration = buffDuration })
        end))
    end
end

return Ability
