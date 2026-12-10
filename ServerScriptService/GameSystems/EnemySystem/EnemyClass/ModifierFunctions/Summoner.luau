local ServerScriptService = game:GetService("ServerScriptService")

local MaidClass = require("@packages/Maid")

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local SPAWN_DELAY = 0.25

-- Every SpawnInterval seconds, summons SummonEnemies until SpawnCap living summons exist.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    local replicaData = enemy.Replica.Data
    local spawnedEnemies = 0

    local SPAWN_INTERVAL = modifier.Data.SpawnInterval
    local SPAWN_CAP = modifier.Data.SpawnCap

    local summonTypes = replicaData.SummonEnemies or modifier.Data.SummonEnemies
    local gameClass = enemy.GameClass
    local timeManager = enemy.TimeManager

    modifier:OnInterval(SPAWN_INTERVAL, function()
        if spawnedEnemies >= SPAWN_CAP then
            return
        end
        if not gameClass or not next(gameClass) then
            return
        end

        local hasDawnModifier = enemy:HasModifier("Dawn")
        local waveIndex = gameClass:GetWave()

        for _, summonEnemyInfo in summonTypes do
            local tags = summonEnemyInfo.Modifiers or {}
            local amount = summonEnemyInfo.Amount or 1
            local enemyType = summonEnemyInfo.Type or "Basic 1"
            local shield = summonEnemyInfo.Shield or 0

            local enemyHealth = gameClass:GetEnemyHealth({ Type = enemyType }, waveIndex)
            local healthScaling = gameClass:GetHealthScaling(waveIndex)
            local maxHealth = enemyHealth * healthScaling

            if hasDawnModifier then
                maxHealth = math.max(maxHealth * 0.01, 1)
                shield = 5
            end

            local cloneInfo = {
                Type = enemyType,

                MaxHealth = maxHealth,
                Health = maxHealth,
                Shield = shield,
                Modifiers = tags,

                PathIndex = enemy:GetPathIndex(),
                PathProgress = enemy.PathProgress,
                WaypointIndex = replicaData.WaypointIndex,
                Sandbox = enemy.Sandbox,

                IgnoreBattlepassEXP = true
            }

            maid:Add(task.spawn(function()
                for _ = 1, amount do
                    timeManager:Wait(SPAWN_DELAY)
                    if not gameClass or not next(gameClass) then
                        return
                    end

                    local players = gameClass:GetPlayers()
                    local player = players and players[1]

                    local newEnemy = gameClass:SpawnEnemy(cloneInfo, player)
                    if not newEnemy then
                        continue
                    end

                    -- Count only summons that actually spawned, so failures do not eat
                    -- the cap.
                    spawnedEnemies += 1
                    maid:Add(newEnemy.Destroyed:Once(function()
                        spawnedEnemies -= 1
                    end))
                end
            end))
        end
    end)
end
