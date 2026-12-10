local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

--[[
    Razorjaw will teleport to base and begin slashing down the whole path, resetting to original position when hitting the enemy spawn.
    During this ability, every $SlashDownPath attack will increase Razorjaw's damage by {1}%
]]

local Ability = {}

local function getSummonName(unit: UnitClass.Class)
    if unit:IsShiny() then
        return "GrimmjowShinySummon"
    end
    local skinName = unit:GetSkinName()
    if skinName then
        return skinName .. "Summon"
    end
    return "GrimmjowSummon"
end

-- He slashes the whole path, so auto waits for any enemy on his map rather than one in
-- range
function Ability.CanAutoUse(unit: UnitClass.Class): boolean
    return next(EnemyClass.GetAll(unit:GetGameID(), unit:GetMapID())) ~= nil
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass
    local damageMulti = parameters[1] and parameters[1] / 100 or 0.1

    -- Cleanup
    abilityMaid:Destroy()

    -- Pause timer
    local timer = unit:GetTimer("GrimmjowPassive1")
    if timer then
        local isPaused = timer:IsPaused()
        timer:Pause()

        abilityMaid:Add(function()
            if not timer or not next(timer) then
                return
            end
            if isPaused then
                return
            end
            timer:Resume()
        end)
    end

    -- Pause Attack loop
    unit:PauseAttackLoop()
    unit:ClearQueuedAttacks()
    unit:StopAttack()

    abilityMaid:Add(function()
        unit:ClearQueuedAttacks()
        unit:ResumeAttackLoop()
        unit:StopAttack()
    end)

    -- Start up
    local delayedThread = task.defer(function()
        -- Needed
        unit.MatchTimeManager:Wait(0.1)

        unit:CastVFX({ SkillName = "AbilityStart", TargetCFrame = unit:GetCFrame() })
        unit.TimeManager:wait(0.3 + 0.7)

        -- Hide Model
        unit:HideModel()
        abilityMaid:Add(function()
            unit:ShowModel()
        end)

        -- Spawn summon
        local summonSpeed = 30
        local summonRange = 10

        local origin = unit:GetCFrame()
        local range = 99_999
        local closestPathIndex = PassiveUtils:FindClosestPathIndex(unit, origin, range, true)
        if not closestPathIndex then
            return
        end

        local summonName = getSummonName(unit)
        local newSummon = PassiveUtils:SpawnSummon(unit, {
            Health = unit:GetDamage(),
            Name = "Razorjaw",
            IgnoreHitDamage = true,
            HitDetectionDisabled = true,
            PathIndex = closestPathIndex,

            ModelName = summonName,
            Speed = summonSpeed
        })

        if not newSummon then
            abilityMaid:Destroy()
            return
        end

        -- Attack loop
        local interval = summonRange / summonSpeed
        local tracked = {}

        local currBuff

        abilityMaid:Add(PassiveUtils:RunInterval(unit, interval, function(total)
            local enemiesInRange =
                PassiveUtils:GetEnemiesInRange(unit, { Range = summonRange, Origin = newSummon:GetCFrame() })

            unit:CastVFX({
                SkillName = "AbilitySlash",
                TargetCFrame = newSummon:GetCFrame()
            })

            local newValue = damageMulti * total

            if currBuff then
                currBuff:SetValue(newValue)
            else
                currBuff = unit:ApplyBuff(unit, {
                    Stat = "Damage",
                    Value = newValue,
                    Type = "Multiply",
                    Source = unit,
                    SourceText = "$" .. script.Name
                })

                abilityMaid:Add(currBuff)
            end

            -- local multi = 1 + (damageMulti * total) local damage = unit:GetDamage() *
            -- multi

            local damage = unit:GetDamage()
            local damageParams = { Damage = damage, AttackType = "Default" }
            local _isCrit = unit:CalculateCrit(damageParams)

            for _, enemy in enemiesInRange do
                if not PassiveUtils:IsValidEnemy(enemy) then
                    continue
                end
                if tracked[enemy] then
                    continue
                end
                unit:DamageEnemy(enemy, damageParams)
                tracked[enemy] = true
            end
        end, unit.MatchTimeManager))

        -- Cleanup
        abilityMaid:Add(newSummon.Destroyed:Once(function()
            abilityMaid:Destroy()
            table.clear(tracked)
        end))
    end)

    abilityMaid:Add(delayedThread)
end

return Ability
