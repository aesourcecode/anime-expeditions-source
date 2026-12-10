local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)
local Maid = require("@packages/Maid")
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

return function(self)
    local gameClass = self.GameClass
    local config = GameUpgradesInfo:GetBonus(script.Name)
    local lastFired = -config.Cooldown

    local function spawnLightningArc(unit)
        local arcMaid = Maid.new()

        local pathIndex = PassiveUtils:FindRelevantPathIndex(unit) or 1
        local origin = unit:GetCFrame()
        local waypoints = unit.MapClass:GetPath(pathIndex)
        local range = unit:GetStat("Range")

        local closest = EnemyUtils:FindClosestCFrameOnPath(waypoints, origin.Position, range, true)
        local furthest = EnemyUtils:FindFurthestCFrameOnPath(waypoints, origin.Position, range, true)

        if not closest or not furthest then
            arcMaid:Destroy()
            return
        end

        local closestW, closestP = EnemyUtils:FindWaypointIndexFromCFrame(waypoints, closest)
        local furthestW, furthestP = EnemyUtils:FindWaypointIndexFromCFrame(waypoints, furthest)

        -- Spawn visual orbs
        local orb1 = PassiveUtils:SpawnSummon(unit, {
            Name = "Lightning Orb",
            ModelName = "JudarSummon",
            ForcedCFrame = closest,
            IgnoreHitDamage = true
        })
        if not orb1 then
            return
        end
        arcMaid:Add(orb1)

        arcMaid:Add(PassiveUtils:SpawnSummon(unit, {
            Name = "Lightning Orb",
            ModelName = "JudarSummon",
            ForcedCFrame = furthest,
            IgnoreHitDamage = true
        }))

        unit.Replica:FireAllClients("JudarBeam", waypoints, closest.Position, furthest.Position)
        arcMaid:Add(function()
            unit.Replica:FireAllClients("JudarBeam")
        end)

        -- Interval damage to enemies within arc bounds
        arcMaid:Add(PassiveUtils:RunInterval(unit, config.Interval or 1, function()
            PassiveUtils:CallOnEnemiesInRange(unit, nil, function(enemy)
                if not PassiveUtils:IsValidEnemy(enemy) then
                    return
                end

                local enemyWaypoint = enemy:GetWaypointIndex() + 1
                local enemyProgress = enemy.PathProgress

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
                    Damage = unit:GetDamage() * (config.DamageMultiplier or 0.1),
                    AttackType = "Extra"
                })
            end)
        end, unit.MatchTimeManager))

        return arcMaid
    end

    local function tryFire(unit)
        if gameClass.TimeManager.Time - lastFired < config.Cooldown then
            return
        end
        if math.random(1, 100) > config.Chance then
            return
        end
        if not unit:FindTarget() then
            return
        end

        lastFired = gameClass.TimeManager.Time

        local arcMaid = spawnLightningArc(unit)
        if not arcMaid then
            return
        end

        -- Clean up arc after duration
        unit.MatchTimeManager:Delay(config.Duration or 5, function()
            arcMaid:Destroy()
        end)
    end

    local function connectUnit(unit)
        if unit:GetElement() ~= "Storm" then
            return
        end
        self.CardMaid:GiveTask(unit.AttackEnded:Connect(function()
            tryFire(unit)
        end))
    end

    self:ConnectUnits(function(unit)
        connectUnit(unit)
    end)
end
