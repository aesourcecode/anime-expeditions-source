local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))
local TagInfo = Information.EnemyModifiers.List.Splitter

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local SPAWN_DELAY = 0.25

-- On death, splits into SummonEnemies at its current path position.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    local replicaData = enemy.Replica.Data
    local summonTypes = replicaData.SummonEnemies or TagInfo.SummonEnemies
    local gameClass = enemy.GameClass
    local timeManager = enemy.TimeManager
    local spawnInfo = enemy:GetSpawnInfo()

    modifier:OnDeath(function()
        -- e.g. $Possession: it comes back as a summon instead
        if not enemy:CanSpawnOnDeath() then
            return
        end

        local hasDawnModifier = enemy:HasModifier("Dawn")

        for _, summonEnemyInfo in summonTypes do
            local tags = summonEnemyInfo.Modifiers or enemy:GetModifiers(true)
            local amount = summonEnemyInfo.Amount or 1
            local shield = summonEnemyInfo.Shield or 0
            local maxHealth = replicaData.MaxHealth * (TagInfo.SummonHealthPercent / 100)

            if hasDawnModifier then
                maxHealth = math.max(maxHealth * 0.01, 1)
                shield = 5
            end

            local cloneInfo = TableUtils.Merge(spawnInfo, {
                MaxHealth = maxHealth,
                Health = maxHealth,

                PathProgress = enemy.PathProgress,
                WaypointIndex = replicaData.WaypointIndex,
                Shield = shield,
                Modifiers = tags,
                IgnoreBattlepassEXP = true
            })

            -- Must outlive this enemy (and therefore the modifier maid): lives on the
            -- game maid.
            gameClass.GameMaid:Add(task.spawn(function()
                for _ = 1, amount do
                    timeManager:Wait(SPAWN_DELAY)
                    if not gameClass or not next(gameClass) then
                        return
                    end

                    local players = gameClass:GetPlayers()
                    local player = players and players[1]
                    gameClass:SpawnEnemy(cloneInfo, player)
                end
            end))
        end
    end)
end
