local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)

local GetoPhase1 = {}
GetoPhase1.__index = GetoPhase1

export type Class = typeof(setmetatable(
    {} :: {
        Owner: EnemyClass.Class,
        Properties: {}?,
        Maid: Maid.Class
    },
    GetoPhase1
))

function GetoPhase1.new(owner: EnemyClass.Class, properties: {}?): Class
    local self = setmetatable({
        Owner = owner,
        Properties = properties,
        SpawnedEnemies = {},
        SummonCount = 0,
        Maid = Maid.new()
    }, GetoPhase1)

    return self
end

--[[
    Every X seconds, summons between three monsters, each having different mechanics.
    Summoned enemies will be enhanced with more hp, and more modifiers.

  • Cage ◦ Picks a random unit on field (excluding farms) and cages them, completely
  disabling that unit’s attacks and it’s passives. • Fear ◦ Instills the “Fear” status
  effect on all units for x intervals. ◦ Fear Status Effect: X% stat decrease all units on
  field • Warlock ◦ All enemies on field gains x shield every x seconds, and X% movement
  speed increase.
]]

function GetoPhase1.Initialize(self: Class)
    local owner = self.Owner

    local interval = self.Properties.SpawnInterval
    self.Maid.StartLoop = task.spawn(function()
        while next(owner) and owner.Alive do
            owner.TimeManager:Wait(interval)
            self:SpawnEnemy()
        end
    end)

    self.Maid:GiveTask(owner.Died:Connect(function()
        if self.SummonCount > 3 then
            return
        end
        for _, player in owner.GameClass:GetPlayers() do
            Nodes.QUEST_INCREMENT_OBJECTIVE:InvokeSelf(
                player,
                "CursedSummonerDeath",
                1,
                owner.GameClass:GetParameters()
            )
        end
    end))
end

function GetoPhase1.GetRandomModifier(self: Class): string
    local modifiers = self.Properties.Modifiers
    return modifiers[math.random(1, #modifiers)]
end

function GetoPhase1.GetEnemyType(self: Class): string
    local enemyTypes = self.Properties.EnemyTypes
    return enemyTypes[math.random(1, #enemyTypes)]
end

function GetoPhase1.SpawnEnemy(self: Class)
    local owner = self.Owner
    local gameClass = owner.GameClass
    if not gameClass or not next(gameClass) then
        return
    end

    local mapClass = gameClass.MapClass
    local enemyType = self:GetEnemyType()
    local spawnInfo = owner:GetSpawnInfo()

    local batch = { Type = enemyType }
    local waveIndex = gameClass:GetWave()
    local enemyHealth = gameClass:GetEnemyHealth(batch, waveIndex)
    local healthScaling = gameClass:GetHealthScaling(waveIndex)
    local displayName = gameClass:GetEnemyNameFromType(enemyType)
    local modelName = gameClass:GetModelNameFromType(enemyType)
    local enemyTypeInfo = gameClass:GetEnemyInfoFromType(enemyType)

    local ratio = mapClass:GetPathProgressRatio(spawnInfo.PathIndex, owner:GetWaypointIndex(), owner.PathProgress)
    local path = gameClass:GetEnemySpawnPath(batch)
    local safeWaypointIndex, safePathProgress = mapClass:GetWaypointFromRatio(path, ratio)

    local parameters = {
        Name = displayName,
        ModelName = modelName,
        Type = enemyType,
        Health = enemyHealth * healthScaling,
        Speed = batch.Speed,
        Shield = batch.Shield,
        Modifiers = batch.Modifiers or enemyTypeInfo.Modifiers or {},
        Mechanics = enemyTypeInfo.Mechanics,
        PathProgress = safePathProgress,
        WaypointIndex = safeWaypointIndex,
        PathIndex = path,
        Batch = batch,
        Wave = waveIndex,
        Scale = 1.5,
        BypassPause = true,
        SpawnEffect = "GetoSummon"
    }

    local enemy = gameClass:SpawnEnemy(parameters)
    if not enemy then
        return
    end

    -- enemy.Replica:FireAllClients("vfx", "Emit", { VFX = "GetoSummon" })

    self.SummonCount += 1

    table.insert(self.SpawnedEnemies, enemy)
    self.Maid:GiveTask(enemy.Died:Connect(function()
        local index = table.find(self.SpawnedEnemies, enemy)
        if index then
            table.remove(self.SpawnedEnemies, index)
        end
    end))

    return enemy
end

function GetoPhase1.Destroy(self: Class)
    for _, enemy in self.SpawnedEnemies do
        if enemy and next(enemy) and enemy.Alive then
            enemy:Destroy()
        end
    end
    table.clear(self.SpawnedEnemies)

    self.Maid:Destroy()
    table.clear(self)
    setmetatable(self, nil)
end

return GetoPhase1
