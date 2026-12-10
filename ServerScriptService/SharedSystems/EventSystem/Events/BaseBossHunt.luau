local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local BaseBossHunt = {}
BaseBossHunt.__index = BaseBossHunt

type BaseBossHunt = typeof(setmetatable({} :: {}, BaseBossHunt))
export type Class = BaseBossHunt & EventClass.Class

function BaseBossHunt.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, BaseBossHunt) :: Class
    setmetatable(BaseBossHunt, EventClass)

    return self
end

function BaseBossHunt.OnStart(self: Class)
    EventClass.OnStart(self)

    for _, activeGame in Nodes.GET_ACTIVE_GAMES:InvokeSelf() do
        self:ConnectGame(activeGame)
    end
    self.ActiveMaid:GiveTask(Nodes.GAME_STARTED:Connect(function(newGame: GameClass.Class)
        self:ConnectGame(newGame)
    end))
end

-- // Milestone
function BaseBossHunt.GetTotalClears(self: Class, playerClass: PlayerClasses.Class): number
    return playerClass:Get({ "EventData", self.EventInfo.DataKey, "TotalClears" }) or 0
end

function BaseBossHunt.GetClaimedMilestones(self: Class, playerClass: PlayerClasses.Class): {}
    return playerClass:Get({ "EventData", self.EventInfo.DataKey, "ClaimedMilestones" }) or {}
end

function BaseBossHunt.IncrementMilestone(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local dataKey = self.EventInfo.DataKey
    local totalClears = self:GetTotalClears(playerClass) + 1
    playerClass:ReconcileSet({ "EventData", dataKey, "TotalClears" }, totalClears)
end

function BaseBossHunt.ClaimMilestones(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    if not playerClass:Debounce("ClaimMilestones", 1) then
        playerClass:SendWarning(`Please wait and try again!`)
        return
    end

    local dataKey = self.EventInfo.DataKey
    local totalClears = self:GetTotalClears(playerClass)
    local claimedMilestones = self:GetClaimedMilestones(playerClass)

    for milestone, rewards in self.EventInfo.Milestones do
        local key = tostring(milestone)
        if totalClears < milestone then
            continue
        end
        if claimedMilestones[key] then
            continue
        end

        playerClass:ReconcileSet({ "EventData", dataKey, "ClaimedMilestones", key }, true)
        playerClass:TryRewardEntries(rewards, nil, nil, nil, { SourceType = "BossHunt", SourceSku = "Milestone" })
    end
end

-- // Boss
function BaseBossHunt.CanSpawnBoss(self: Class, gameClass: GameClass.Class): boolean
    for player, gamePlayer in gameClass.GamePlayers do
        local playerClass = gamePlayer.PlayerClass
        if not playerClass then
            continue
        end

        if not playerClass:ReachedCounterTracker(self.EventInfo.DataKey, self.EventInfo.ClearLimit) then
            return true
        end
    end
    return false
end

function BaseBossHunt.ConnectGame(self: Class, gameClass: GameClass.Class)
    local currentBoss = self.EventInfo:GetCurrentBoss()
    local gameParams = gameClass:GetParameters()
    local availableGamemodes = self.EventInfo.AvailableGamemodes

    if not table.find(availableGamemodes, gameParams.Gamemode) then
        return
    end

    local lastSpawnTime = gameClass.TimeManager.Time
    self.ActiveMaid:GiveTask(gameClass.WaveStarted:Connect(function()
        if gameClass.TimeManager.Time - lastSpawnTime < 30 then
            return
        end

        gameClass.GameMaid:GiveTask(gameClass.TimeManager:Delay(math.random(2, 6), function()
            local random = math.random(0, 100)
            if random > 10 then
                return
            end
            if not gameClass:IsActive() then
                return
            end
            if not self:CanSpawnBoss(gameClass) then
                return
            end

            local enemyType = "Boss 1"
            local batch = { Type = enemyType }
            local waveIndex = gameClass:GetWave()
            local waveEnemies = gameClass:GetWaveEnemies(waveIndex)
            local sourceBatch = waveEnemies[1] or {}

            local enemyHealth = gameClass:GetEnemyHealth(batch, waveIndex)
            local healthScaling = gameClass:GetHealthScaling(waveIndex)
            local path = gameClass:GetEnemySpawnPath(sourceBatch)

            local enemy = gameClass:SpawnEnemy({
                Name = currentBoss,
                ModelName = currentBoss,
                Type = enemyType,
                Health = (enemyHealth * healthScaling) * 3,
                Speed = batch.Speed,
                Shield = batch.Shield,
                Modifiers = batch.Modifiers or {},
                Batch = batch,
                PathIndex = path,
                Wave = waveIndex,
                DisabledBaseDamage = true
            })
            if not enemy then
                return
            end

            gameClass:SendGameWarning({
                Text = `{currentBoss} Appeared!`,
                SubText = `A random boss has invaded the stage!\nDefeat them to obtain loot chests!`,
                Duration = 5,
                UseOsTime = true
            })

            gameClass.GameMaid:GiveTask(enemy.Died:Connect(function(damageInfo, assistedUnits, assistedPlayers)
                for player, _ in assistedPlayers do
                    self:GrantRewards(player, gameClass)
                end
            end))
        end))
    end))
end

function BaseBossHunt.GrantRewards(self: Class, player: Player, gameClass: GameClass.Class?)
    local playerClass = PlayerClasses[player]
    if not playerClass or playerClass:ReachedCounterTracker(self.EventInfo.DataKey, self.EventInfo.ClearLimit) then
        return
    end

    playerClass:AddCounterTracker(self.EventInfo.DataKey, self.EventInfo.ClearLimitInterval, 1)

    local rewards = self.EventInfo.BossRewards
    local gamePlayer = gameClass and gameClass:GetGamePlayer(player)
    if gamePlayer then
        gamePlayer:AddRewardDrops(rewards)
    else
        playerClass:AddRewardEntries(rewards, nil, true, nil, { SourceType = "Event" })
    end
    self:IncrementMilestone(player)
end

-- Requests
function BaseBossHunt.Request_ClaimMilestones(self: Class, player: Player)
    return self:ClaimMilestones(player)
end

return BaseBossHunt
