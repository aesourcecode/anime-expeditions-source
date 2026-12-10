local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)

local ExpeditionCellBoss = {}
ExpeditionCellBoss.__index = ExpeditionCellBoss

export type Class = typeof(setmetatable(
    {} :: {
        Owner: EnemyClass.Class,
        Properties: {}?,

        SpawnedEnemies: {},
        KillCount: number,
        PhaseTriggered: boolean,

        Maid: Maid.Class
    },
    ExpeditionCellBoss
))

function ExpeditionCellBoss.new(owner: EnemyClass.Class, properties: {}?): Class
    local self = setmetatable({
        Owner = owner,
        Properties = properties,

        SpawnedEnemies = {},
        KillCount = 0,
        PhaseTriggered = false,

        Maid = Maid.new()
    }, ExpeditionCellBoss)

    return self
end

--[[
    Instead of spawning normal enemies; spawn cell jrs.
    Every 25 of these jrs killed, deal 10% max hp dmg to the boss

    50% phase;
    despawn all jrs, stop boss for a few seconds, then continue spawning the jrs but now with random modifiers
    boss also gains veil
]]

function ExpeditionCellBoss.Initialize(self: Class)
    local owner = self.Owner
    local gameClass = owner.GameClass

    owner:MakeUntargetable()

    gameClass:SendGameWarning({
        Text = "Bioinsect is immune!",
        SubText = "Eliminate all of his jrs to damage him!",
        Duration = 4,
        UseOsTime = true
    })

    -- Can turn this off in enemy info
    if self.Properties.ManageEnemySpawning then
        self.Maid.StartLoop = task.spawn(function()
            while next(owner) and owner.Alive do
                owner.TimeManager:wait(self.Properties.SpawnInterval)
                self:SpawnEnemy()
            end
        end)
    else
        -- Can listen to normal enemy deaths, to add to counter here instead..
    end
end

function ExpeditionCellBoss.GetEnemyType(self: Class): string
    local enemyTypes = self.Properties.EnemyTypes
    return enemyTypes[math.random(1, #enemyTypes)]
end

function ExpeditionCellBoss.GetJrModifiers(self: Class): { string }
    if not self.PhaseTriggered then
        return {}
    end
    return self.Properties.PhaseVariantModifiers or {}
end

function ExpeditionCellBoss.SpawnEnemy(self: Class)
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

    local currentWaypoint = owner:GetWaypointIndex()

    -- controll spawn location for enemy, closer to currentWaypoint == closer to payload
    local waypointIndex = math.random(math.max(currentWaypoint - 3, 1), currentWaypoint)

    local ratio = mapClass:GetPathProgressRatio(spawnInfo.PathIndex, waypointIndex, owner.PathProgress)
    local path = gameClass:GetEnemySpawnPath(batch)
    local safeWaypointIndex, safePathProgress = mapClass:GetWaypointFromRatio(path, ratio)

    local parameters = {
        Name = displayName,
        ModelName = modelName,
        Type = enemyType,
        Health = enemyHealth * healthScaling,
        Speed = batch.Speed,
        Shield = batch.Shield,
        Modifiers = self:GetJrModifiers(),
        Mechanics = enemyTypeInfo.Mechanics,
        PathProgress = safePathProgress,
        WaypointIndex = safeWaypointIndex,
        PathIndex = path,
        Batch = batch,
        Wave = waveIndex,
        BypassPause = true
    }

    local enemy = gameClass:SpawnEnemy(parameters)
    if not enemy then
        return
    end

    table.insert(self.SpawnedEnemies, enemy)
    self.Maid[`Enemy_{enemy}`] = enemy.Died:Connect(function()
        self:OnJrKilled(enemy)
    end)

    return enemy
end

function ExpeditionCellBoss.OnJrKilled(self: Class, enemy: EnemyClass.Class)
    local index = table.find(self.SpawnedEnemies, enemy)
    if index then
        table.remove(self.SpawnedEnemies, index)
    end
    self.Maid[`Enemy_{enemy}`] = nil

    self.KillCount += 1
    local killThreshold = self.Properties.KillThreshold
    if self.KillCount < killThreshold then
        return
    end

    self.KillCount -= killThreshold
    self:DamageBoss()
end

function ExpeditionCellBoss.DamageBoss(self: Class)
    local owner = self.Owner
    if not next(owner) or not owner.Alive then
        return
    end

    local maxHealth = owner:GetMaxHealth()
    local damagePercent = self.Properties.ThresholdDamagePercent
    local damage = maxHealth * (damagePercent / 100)

    if self.PhaseTriggered then
        damagePercent = self.Properties.Phase2ThresholdDamagePercent
        damage = maxHealth * (damagePercent / 100)
    end
    owner:TakeDamage(damage)
    local healthTrigger = self.Properties.Health_Trigger
    local healthRatio = owner:GetHealth() / maxHealth
    if healthRatio * 100 <= healthTrigger then
        self:TriggerPhase()
    end
end

function ExpeditionCellBoss.TriggerPhase(self: Class)
    if self.PhaseTriggered then
        return
    end
    self.PhaseTriggered = true

    local owner = self.Owner
    local gameClass = owner.GameClass

    gameClass:SendGameWarning({
        Text = "Bioinsect is entering a Phase!",
        SubText = "They're stronger, eliminate them quickly!",
        Duration = 3,
        UseOsTime = true
    })
    self.Properties.SpawnInterval = self.Properties.SpawnInterval * 0.75

    self.Maid.PhaseTransition = task.spawn(function()
        owner.TimeManager:Wait(3)

        for _, enemy in self.SpawnedEnemies do
            if enemy and next(enemy) and enemy.Alive then
                enemy:Destroy()
            end
        end
        table.clear(self.SpawnedEnemies)

        owner:AddModifiers(self.Properties.PhaseModifiers or {})
    end)
end

function ExpeditionCellBoss.Destroy(self: Class)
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

return ExpeditionCellBoss
