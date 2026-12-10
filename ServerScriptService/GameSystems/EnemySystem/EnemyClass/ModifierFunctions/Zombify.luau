local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))
local TagInfo = Information.EnemyModifiers.List.Zombify

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local MAX_RANGE = TagInfo.Range
local HEALTH_PERCENTAGE = TagInfo.HealthPercent
local BLACKLIST_TAGS = TagInfo.BlacklistTags

-- When another enemy within Range is removed, raises a zombified clone of it after 1s.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    local gameClass = enemy.GameClass
    local timeManager = enemy.TimeManager

    modifier:OnEvent(gameClass.EnemyRemoved, function(_, otherEnemy)
        local cloneHealth = otherEnemy.Replica.Data.MaxHealth * (HEALTH_PERCENTAGE / 100)
        local spawnInfo = otherEnemy:GetSpawnInfo()

        local modifiers = otherEnemy:GetModifiers(true)
        table.insert(modifiers, "Zombified")

        local cloneInfo = TableUtils.Merge(spawnInfo, {
            MaxHealth = cloneHealth,
            Health = cloneHealth,
            Shield = 0,

            PathProgress = otherEnemy.PathProgress,
            WaypointIndex = otherEnemy.Replica.Data.WaypointIndex,
            Modifiers = modifiers,
            IgnoreBattlepassEXP = true,

            SpawnEffect = "Zombie",
            DeadEffect = ""
        })

        maid:Add(task.spawn(function()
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
    end, function(otherEnemy)
        if not otherEnemy or not next(otherEnemy) then
            return false
        end
        if otherEnemy:GetId() == enemy:GetId() then
            return false
        end
        -- e.g. $Possession: it comes back as a summon instead
        if not otherEnemy:CanSpawnOnDeath() then
            return false
        end

        local cf, otherCf = enemy:GetCFrame(), otherEnemy:GetCFrame()
        if not cf or not otherCf then
            return false
        end
        if (otherCf.Position - cf.Position).Magnitude > MAX_RANGE then
            return false
        end

        -- GetModifiers() returns an array; the old code indexed it by tag name and never
        -- matched.
        local otherTags = otherEnemy:GetModifiers()
        for _, tag in BLACKLIST_TAGS do
            if table.find(otherTags, tag) then
                return false
            end
        end

        return true
    end, "Zombify")
end
