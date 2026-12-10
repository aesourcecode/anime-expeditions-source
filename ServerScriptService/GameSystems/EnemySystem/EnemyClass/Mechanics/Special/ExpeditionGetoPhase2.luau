local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Phases = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass.Mechanics.Base.Phases)

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local MeterClass = require(ServerScriptService.GameSystems.MeterSystem.MeterClass)

local GetoPhase2 = {}
GetoPhase2.__index = GetoPhase2

export type Class = typeof(setmetatable(
    {} :: {
        Owner: EnemyClass.Class,
        Properties: {}?,
        Maid: Maid.Class
    },
    GetoPhase2
))

function GetoPhase2.new(owner: EnemyClass.Class, properties: {}?): Class
    local self = setmetatable({
        Owner = owner,
        Properties = properties,

        SpawnedEnemies = {},
        Result = false,

        Maid = Maid.new()
    }, GetoPhase2)

    return self
end

function GetoPhase2.Initialize(self: Class)
    local owner = self.Owner
    self.Phase = Phases.Get(owner, "ExpeditionGeto", {
        Signals = { owner.HealthChanged }
    })

    owner.Replica:Set({ "Thresholds" }, self.Properties.Thresholds)
    self.Phase:Register(self, function(owner)
        return self.Result == false and owner:GetRemainHealthPercent() <= self.Properties.Health_Trigger / 100
    end, self.Properties.Priority or 1)
end

--[[
Boss starts a countdown and summons all 3 of his monsters. When countdown ends he will
absorb his 3 monsters and heal based off the monsters hp.

If player defeats all 3 monsters within the countdown; the boss gets severely weakened,
stops summoning his enemies, stops attacking, and takes X% more damage from all sources.

Boss will take reduced damage (or take normal damage) during phase.
]]

function GetoPhase2.SpawnEnemy(self: Class, enemyType: string)
    local owner = self.Owner
    local gameClass = owner.GameClass
    if not gameClass or not next(gameClass) then
        return
    end

    local mapClass = gameClass.MapClass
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
        Scale = 2,
        BypassPause = true,
        SpawnEffect = "GetoSummon"
    }
    return gameClass:SpawnEnemy(parameters)
end

function GetoPhase2.EnterPhase(self: any)
    local owner = self.Owner
    local gameClass = owner.GameClass

    local countdownDuration = self.Properties.Countdown
    local enemyTypes = self.Properties.EnemyTypes

    self.Maid.ReducedDamage = owner:AddDebuff("Damage", -self.Properties.ReducedDamage)

    gameClass:SendGameWarning({
        Text = `Watch out!`,
        SubText = `The boss is entering a phase!`,
        Duration = 3,
        UseOsTime = true
    })

    local countdownMeter = MeterClass.new({
        MaxValue = countdownDuration,
        Value = countdownDuration,
        DisplayName = "Absorption",
        Suffix = "s",
        Formatting = "Format",
        FillColor = "Purple",
        TooltipTitle = "Absorption Cooldown",
        TooltipDescription = "Defeat all monsters before time runs out!"
        -- Hidden = true,
    })
    countdownMeter.Replica:SetParent(owner.Replica)
    self.CountdownMeter = countdownMeter

    local enemiesKilled, totalEnemies = 0, #enemyTypes
    for _, enemyType in enemyTypes do
        local enemy = self:SpawnEnemy(enemyType)
        if not enemy then
            totalEnemies -= 1
            continue
        end
        table.insert(self.SpawnedEnemies, enemy)

        self.Maid:GiveTask(enemy.Died:Connect(function()
            enemiesKilled += 1
            if enemiesKilled >= totalEnemies then
                self:KilledAll()
            end
        end))
    end

    self.Maid:GiveTask(owner.Died:Connect(function()
        self.Result = self.Result or "BossDied"
        self:ExitPhase()
    end))

    local thread
    thread = task.spawn(function()
        while countdownDuration > 0 do
            owner.TimeManager:wait(1)
            if self.CountdownMeter ~= countdownMeter then
                return
            end
            countdownDuration -= 1
            countdownMeter:Set(countdownDuration)
        end
        self:TimeRanOut()
    end)
    self.Maid.CountdownThread = function()
        task.cancel(thread)
    end
end

function GetoPhase2.KilledAll(self: any)
    if self.Result then
        return
    end
    self.Result = "Success"

    self.Maid.ReducedDamage = nil
    self.Maid.CountdownThread = nil
    local meter = self.CountdownMeter
    self.CountdownMeter = nil
    if meter and next(meter) then
        meter:Destroy()
    end

    local owner = self.Owner
    if not owner or not next(owner) or not owner.Alive then
        return
    end
    owner:AddDebuff("Damage", self.Properties.WeakenDebuff)

    local phase1 = owner.Mechanics:Get("ExpeditionGetoPhase1")
    if phase1 then
        phase1.Maid.StartLoop = nil
    end

    self.Phase:Update()
end

function GetoPhase2.TimeRanOut(self: any)
    if self.Result then
        return
    end
    self.Result = "Failed"

    self.Maid.ReducedDamage = nil
    self.Maid.CountdownThread = nil
    local meter = self.CountdownMeter
    self.CountdownMeter = nil
    if meter and next(meter) then
        meter:Destroy()
    end

    local owner = self.Owner
    if not owner or not next(owner) or not owner.Alive then
        return
    end

    local totalHeal = 0
    for _, enemy in self.SpawnedEnemies or {} do
        if enemy and next(enemy) and enemy.Alive then
            totalHeal += enemy:GetHealth()
            enemy:Destroy()
        end
    end

    if totalHeal > 0 then
        owner:AddHealth(totalHeal)
    end

    self.Phase:Update()
end

function GetoPhase2.ExitPhase(self: any)
    local owner = self.Owner
    self.Maid.ReducedDamage = nil
    self.Maid.CountdownThread = nil

    local meter = self.CountdownMeter
    self.CountdownMeter = nil
    if meter and next(meter) then
        meter:Destroy()
    end

    if not self.SpawnedEnemies or not next(self.SpawnedEnemies) then
        return
    end

    for _, enemy in self.SpawnedEnemies do
        if enemy and next(enemy) and enemy.Alive then
            enemy:Destroy()
        end
    end
    table.clear(self.SpawnedEnemies)
end

function GetoPhase2.Destroy(self: Class)
    self:ExitPhase()
    self.Maid:Destroy()
    table.clear(self)
    setmetatable(self, nil)
end

return GetoPhase2
