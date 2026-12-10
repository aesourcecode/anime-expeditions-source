local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
$WeatherFrogs are a stationary path summon. If an enemy walks over $WeatherFrog:
- $WeatherFrog will explode for {1}% of this unit's current damage and apply $Poison in
  {2} range
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damageMulti = parameters[1] and parameters[1] / 100 or 1
    local poisonRange = parameters[2] or 5

    maid:Add(unit:GetSignal("SpawnWeatherFrog"):Connect(function(enemy: UnitClass.Enemy)
        if not enemy or not next(enemy) then
            return
        end

        local frogCFrame = enemy:GetCFrame()
        if not frogCFrame then
            return
        end

        local summonInfo = {
            Name = "Frog",
            ModelName = "WeatherFrog",
            Scale = 0.4,

            Damage = 0,
            Health = 100,

            BypassPause = true,
            Speed = 0,
            Summoner = unit.ID,
            Owner = owner,
            ForcedCFrame = frogCFrame * CFrame.new(0, 1.5, 0)
        }

        local newSummon = gameClass:SpawnSummon(summonInfo, owner)
        if not newSummon then
            return
        end
        maid:Add(newSummon)

        maid:Add(newSummon.Touched:Once(function()
            local damage = unit:GetDamage() * damageMulti
            for _, enemyInRange in PassiveUtils:GetEnemiesInRange(unit, { Range = poisonRange, Origin = frogCFrame }) do
                if not PassiveUtils:IsValidEnemy(enemyInRange) then
                    continue
                end
                unit:DamageEnemy(enemyInRange, { Damage = damage, AttackType = "Extra", SkillName = script.Name })
                unit:ApplyStatusEffect(enemyInRange, "Poison")
            end

            if newSummon.Alive then
                newSummon:Destroy()
            end
        end))
    end))
end
