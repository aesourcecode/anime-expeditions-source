local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local _newRandom = Random.new()

--[[
Summon a $SugarToy every $SugarSPA seconds. (Capacity: {1}).
- $SugarToys will have {2}% of Toy Maker's current damage as health

Upgrade 1:
- Gain +{3} max $SugarToy capacity. (Capacity: {4})

Upgrade 2:
- $SugarToys gain {5}% movement speed

Upgrade 3:
- $SugarToys deal {6}% of their max health as AoE damage on death

Upgrade 4:
- Every {7}th $SugarToy is mutated, dealing +{8}% more damage



Toy Maker will summon $SugarToy instead of attacking.
- $SugarToys will have {1}% of Toy Maker's current damage as health

Upgrade 2:
- $SugarToys gain {2}% movement speed

Upgrade 4:
- $SugarToys deal {3}% of their max health as AoE damage on death

Upgrade 6:
- Every {4}th $SugarToy is mutated, increasing health by {5}%
]]

local function getParams(parameters: {}, upgrade: number, unitStats: {}, totalSpawnCount: number)
    local newParameters = {
        Interval = unitStats.SPA,
        HealthMulti = parameters[1] and parameters[1] / 100 or 1,
        MovementSpeed = 2.4
    }

    if upgrade >= 2 then
        local speedMulti = parameters[2] and parameters[2] / 100 or 0.1
        newParameters.MovementSpeed *= (1 + speedMulti)
    end

    if upgrade >= 4 then
        local splashDamage = parameters[3] and parameters[3] / 100 or 0.1
        newParameters.SplashDamageMulti = splashDamage
    end

    if upgrade >= 6 then
        local summonsToMutate = (parameters[4] or 5) - 1
        local isMutated = (totalSpawnCount > 0 and totalSpawnCount % summonsToMutate == 0)
        local mutatedDamageMulti = parameters[5] and parameters[5] / 100 or 1
        newParameters.IsMutated = isMutated

        if isMutated then
            newParameters.HealthMulti += newParameters.HealthMulti * mutatedDamageMulti
        end
    end

    return newParameters
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass
    local _gameParams = gameClass:GetParameters()
    local totalSpawnCount = 0

    unit:PauseAttackLoop()

    local _gameId = unit:GetGameID()
    local _mapId = unit:GetMapID()

    local timer = unit:GetTimer(script.Name, {
        Interval = unit:GetStat("SPA"),
        DisplayName = "Toy",
        FillGradient = "Exclusive",
        Passive = parameters.Passive
    })
    maid:Add(timer)

    maid:Add(unit.StatsChanged:Connect(function()
        local newSPA = unit:GetStat("SPA")
        if newSPA ~= timer:GetInterval() then
            timer:SetInterval(newSPA)
        end
    end))

    maid:Add(timer.Ticked:Connect(function()
        local unitStats = unit:GetCurrentStats()
        local currentUpgrade = unit:GetUpgrade()

        local origin = unit:GetCFrame()
        local range = unit:GetStat("Range")

        local newParams = getParams(parameters, currentUpgrade, unitStats, totalSpawnCount)
        timer:SetInterval(newParams.Interval)

        local _paths = unit.MapClass:GetPaths()
        local pathsInRange = PassiveUtils:FindPathsInRange(unit, origin, range, true)
        local totalPathCount = GeneralUtils:GetDictLength(pathsInRange)
        if totalPathCount <= 0 then
            return
        end

        local maxPaths = 4
        local pathCount = 0

        for pathIndex, waypoints in pathsInRange do
            -- Cap paths
            if pathCount >= maxPaths then
                break
            end
            pathCount += 1

            -- Spawn new summon
            local summonHealth = unit:GetStat("Damage") * newParams.HealthMulti
            local summonInfo = {
                Name = newParams.IsMutated and "Toy (Mutated)" or "Toy",
                Health = summonHealth / math.min(totalPathCount, maxPaths),
                Speed = newParams.MovementSpeed,
                PathIndex = pathIndex,
                -- BypassPause = true,
                ModelName = "SugarSummon"
            }

            local newSummon = PassiveUtils:SpawnSummon(unit, summonInfo)
            if not newSummon then
                continue
            end

            local function doSplashDamage()
                if newParams.SplashDamageMulti then
                    local splashRange = 5
                    local enemiesInRange = unit:GetEnemiesInRange(splashRange, newSummon:GetCFrame())
                    for _, otherEnemy in enemiesInRange do
                        if not otherEnemy.Alive then
                            continue
                        end
                        unit:DamageEnemy(otherEnemy, { Damage = summonInfo.Health * newParams.SplashDamageMulti })
                    end
                end
            end

            -- Cleanups
            maid:Add(newSummon.Died:Connect(doSplashDamage))
            maid:Add(newSummon)
        end

        totalSpawnCount += 1
    end))

    maid:Add(unit.Stunned:Connect(function(stunInfo)
        local duration = stunInfo.Duration
        if not duration then
            return
        end

        timer:Pause()

        maid:Add(unit.TimeManager:Delay(duration, function()
            timer:Resume()
        end))
    end))
end
