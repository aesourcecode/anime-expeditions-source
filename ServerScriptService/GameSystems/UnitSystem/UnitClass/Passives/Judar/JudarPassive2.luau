local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    On switching to Lightning Element:
    - Summon an $ArcofLightning on the path inside of Dark Mage's range
    - Enemies that are touching $ArcofLightning will take {1}% of Dark Mage's current damage every {2} second
]]

local function findClosestEnemy(unit): UnitClass.Enemy?
    local enemiesInRange = PassiveUtils:GetEnemiesInRange(unit, {
        Range = 99_999,
        SortType = "Progress",
        MaxEnemies = 1
    })
    return enemiesInRange[1]
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damageMulti = parameters[1] and parameters[1] / 100 or 0.1
    local interval = parameters[2] or 1
    local currentMode = nil

    local modeMaid = Maid.new()
    unit.Maid.CurrentMode = modeMaid

    local function spawnLightning(modeName: string)
        if modeName ~= "Lightning" then
            return
        end

        unit.Maid.CurrentMode = modeMaid
        unit:SetOverridedBaseStats({ SkillName = "Skill2" })
        maid:Add(modeMaid)

        -- One arc at a time: respawning (e.g. after a relocation) removes the previous
        -- orbs, beam and damage. Its own key, so the respawn thread (also in modeMaid)
        -- isn't cancelled
        local lightningMaid = Maid.new()
        modeMaid.Lightning = lightningMaid

        -- Find path index
        local pathIndex = PassiveUtils:FindRelevantPathIndex(unit) or 1
        if not pathIndex then
            warn("Unable to find path index")
            return
        end

        -- Get Waypoints
        local origin = unit:GetCFrame()
        local waypoints = unit.MapClass:GetPath(pathIndex)
        if not waypoints then
            return
        end

        -- Find points on path
        local range = unit:GetStat("Range")
        local closest = EnemyUtils:FindClosestCFrameOnPath(waypoints, origin.Position, range, true)
        local furthest = EnemyUtils:FindFurthestCFrameOnPath(waypoints, origin.Position, range, true)

        if not closest or not furthest then
            warn("UNABLE TO FIND PATH IN THIS UNIT RANGE")
            return
        end

        -- Get borders
        local closestW, closestP = EnemyUtils:FindWaypointIndexFromCFrame(waypoints, closest)
        local furthestW, furthestP = EnemyUtils:FindWaypointIndexFromCFrame(waypoints, furthest)

        -- Visualize
        local orb1 = PassiveUtils:SpawnSummon(unit, {
            Name = "Lightning Orb",
            ModelName = "JudarSummon",

            ForcedCFrame = closest,
            IgnoreHitDamage = true
        })
        if not orb1 then
            return
        end
        lightningMaid:Add(orb1)

        lightningMaid:Add(PassiveUtils:SpawnSummon(unit, {
            Name = "Lightning Orb",
            ModelName = "JudarSummon",

            ForcedCFrame = furthest,
            IgnoreHitDamage = true
        }))

        unit.Replica:FireAllClients("JudarBeam", waypoints, closest.Position, furthest.Position)
        lightningMaid:Add(function()
            unit.Replica:FireAllClients("JudarBeam")
        end)
        orb1.Maid:Add(function()
            unit.Replica:FireAllClients("JudarBeam")
        end)

        lightningMaid:Add(PassiveUtils:RunInterval(unit, interval, function()
            PassiveUtils:CallOnEnemiesInRange(unit, { Range = 99_999 }, function(enemy: UnitClass.Enemy)
                if not PassiveUtils:IsValidEnemy(enemy) then
                    return
                end
                local enemyWaypoint = enemy:GetWaypointIndex() + 1
                local enemyProgress = enemy.PathProgress
                if enemy:GetPathIndex() ~= pathIndex then
                    local enemyPath = unit.MapClass:GetPath(enemy:GetPathIndex())
                    local startPoint = enemyPath and enemyPath[enemyWaypoint - 1]
                    local endPoint = enemyPath and enemyPath[enemyWaypoint]
                    if not startPoint or not endPoint then
                        return
                    end

                    local position = startPoint:Lerp(endPoint, enemyProgress)
                    enemyWaypoint, enemyProgress =
                        EnemyUtils:FindWaypointIndexFromCFrame(waypoints, CFrame.new(position))
                    if not enemyWaypoint then
                        return
                    end
                    local pointOnArc = waypoints[enemyWaypoint - 1]:Lerp(waypoints[enemyWaypoint], enemyProgress)
                    -- Route IDs can differ on the same lane; unrelated lanes must not
                    -- take damage.
                    if (position - pointOnArc).Magnitude > 0.1 then
                        return
                    end
                end

                if enemyWaypoint < closestW or enemyWaypoint > furthestW then
                    return
                end
                if enemyWaypoint == closestW and enemyProgress < closestP then
                    return
                end
                if enemyWaypoint == furthestW and enemyProgress > furthestP then
                    return
                end

                unit:DamageEnemy(enemy, {
                    Damage = unit:GetDamage() * damageMulti,
                    AttackType = "Extra"
                })
            end)
        end, unit.MatchTimeManager))
    end

    maid:Add(unit:GetSignal("ModeChanged"):Connect(function(modeName)
        currentMode = modeName
        spawnLightning(modeName)
    end))

    maid:Add(unit.CFrameChanged:Connect(function()
        if currentMode ~= "Lightning" then
            return
        end
        local gameClass = unit.GameClass

        modeMaid:Add(task.spawn(function()
            if not gameClass or not next(gameClass) then
                return
            end
            while gameClass:IsPaused() or not gameClass:IsActive() do
                task.wait()
            end
            spawnLightning(currentMode)
        end))
    end))
end
