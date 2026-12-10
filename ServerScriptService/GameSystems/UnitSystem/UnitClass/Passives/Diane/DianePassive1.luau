local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Summon a $DianeStoneWall every {1} seconds. (Capacity {2})
    - In Base Form: $DianeStoneWall will have {3}% of Lady Giant's current damage as health
    - In Giant Form: $DianeStoneWall will have {4}% of Lady Giant's current damage as health
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local gameId = unit:GetGameID()
    local mapId = unit:GetMapID()
    local spawnedWalls = 0

    local interval = parameters[1] or 10
    local maxCapacity = parameters[2] or 3
    local baseHealthMulti = parameters[3] and parameters[3] / 100 or 0.1
    local giantHealthMulti = parameters[4] and parameters[4] / 100 or 0.1

    local timer = unit:GetTimer(script.Name, {
        Interval = interval,
        FillGradient = "GeoBrown",
        Passive = parameters.Passive
    })
    maid:Add(timer)

    maid:Add(timer.Ticked:Connect(function()
        if spawnedWalls >= maxCapacity then
            return
        end

        local origin = unit:GetCFrame()
        local unitRange = unit:GetStat("Range")
        local closestEnemyId = UnitUtils:FindTargetID("First", origin, 9999, gameId, mapId)
        local closestEnemy = Nodes.GET_ENEMY_BY_ID:InvokeSelf(closestEnemyId)
        local pathIndex = closestEnemy and closestEnemy:GetPathIndex() or 1
        local waypoints = unit.MapClass:GetPath(pathIndex)
        local forcedCFrame = nil

        if not waypoints or not next(waypoints) then
            warn(`Unable to find waypoints for path`, pathIndex)
            return
        end

        if closestEnemy and unit:IsEnemyInRange(closestEnemy) then
            local enemyCFrame = closestEnemy:GetCFrame()
            forcedCFrame = EnemyUtils:FindFurthestCFrameOnPath(waypoints, enemyCFrame.Position, 5, true)
        else
            forcedCFrame = EnemyUtils:FindFurthestCFrameOnPath(waypoints, origin.Position, unitRange, true)
        end
        if not forcedCFrame then
            return
        end

        local currentForm = unit.Replica.Data.CurrentForm

        local multi = currentForm == "Giant" and giantHealthMulti or baseHealthMulti
        local summonHealth = unit:GetStat("Damage") * multi

        local summonInfo = {
            Name = "Stone Wall",
            ModelName = "DianeWall",
            DeadEffect = "EmitRock",

            Health = summonHealth,
            Speed = 0,
            Summoner = unit.ID,
            Owner = owner,
            ForcedCFrame = (forcedCFrame * CFrame.new(0, 1.5, 0))
        }

        local newSummon: UnitClass.Enemy = gameClass:SpawnSummon(summonInfo, owner)
        if not newSummon then
            return
        end
        spawnedWalls += 1

        newSummon.Maid:Add(unit.Upgraded:Connect(function()
            local newDamage = unit:GetStat("Damage")

            local newMaxHealth = math.round(newDamage * multi)
            local newHealth = newMaxHealth

            newSummon:SetMaxHealth(newMaxHealth)
            newSummon:SetHealth(newHealth)
        end))

        newSummon.Destroyed:Once(function()
            spawnedWalls -= 1
        end)

        unit.Maid:Add(newSummon)
        maid:Add(newSummon)
    end))
end
