local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))
local TagInfo = Information.EnemyModifiers.List.Zombie

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local HEALTH_PERCENTAGE = TagInfo.HealthPercent

-- On death, rises again after 1s as a clone with HealthPercent of max health.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    modifier:OnDeath(function()
        -- e.g. $Possession: it comes back as a summon instead
        if not enemy:CanSpawnOnDeath() then
            return
        end

        local replicaData = enemy.Replica.Data
        local cloneHealth = replicaData.MaxHealth * (HEALTH_PERCENTAGE / 100)
        local spawnInfo = enemy:GetSpawnInfo()

        local cloneInfo = TableUtils.Merge(spawnInfo, {
            MaxHealth = cloneHealth,
            Health = cloneHealth,
            Shield = 0,

            PathProgress = enemy.PathProgress,
            WaypointIndex = replicaData.WaypointIndex,
            Modifiers = enemy:GetModifiers(true),
            IgnoreBattlepassEXP = true,
            SpawnEffect = "Zombie",
            YenDropMulti = 0.5
        })

        local gameClass = enemy.GameClass
        local timeManager = enemy.TimeManager

        -- Must outlive this enemy (and therefore the modifier maid): lives on the game
        -- maid.
        gameClass.GameMaid:Add(task.spawn(function()
            timeManager:Wait(1)
            if not gameClass or not next(gameClass) then
                return
            end

            local players = gameClass:GetPlayers()
            local player = players and players[1]
            local newEnemy = gameClass:SpawnEnemy(cloneInfo, player)
            if not newEnemy then
                return
            end
            newEnemy:Pause(2)
        end))
    end)
end
