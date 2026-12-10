local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local EventClass = require("../EventClass")

local BossBountyEvent = {}
BossBountyEvent.__index = BossBountyEvent

type BossBountyEvent = typeof(setmetatable({} :: {}, BossBountyEvent))
export type Class = BossBountyEvent & EventClass.Class

-- wave tables can nest batches. find the Boss entry so we spawn on the same path
local function FindBossBatch(waveEnemies: {}): {}
    for _, batch in waveEnemies do
        if typeof(batch) ~= "table" then
            continue
        end

        if batch[1] and type(batch[1]) == "table" then
            local nestedBossBatch = FindBossBatch(batch)
            if next(nestedBossBatch) then
                return nestedBossBatch
            end
            continue
        end

        local enemyType = batch.Type
        if typeof(enemyType) == "string" and string.sub(enemyType, 1, 4) == "Boss" then
            return batch
        end
    end

    return waveEnemies[1] or {}
end

function BossBountyEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, BossBountyEvent) :: Class
    setmetatable(BossBountyEvent, EventClass)

    return self
end

-- called by EventClass when the event schedule flips active
function BossBountyEvent.OnStart(self: Class)
    EventClass.OnStart(self)

    -- give each player a bounty in EventData if they don't have one
    self.ActiveMaid:GiveTask(Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(
        player: Player,
        playerClass: PlayerClasses.Class
    )
        self:EnsureBounty(player)
    end))

    -- hook live Story games so we can inject the bounty on the final wave
    for _, activeGame in Nodes.GET_ACTIVE_GAMES:InvokeSelf() do
        self:ConnectGame(activeGame)
    end
    self.ActiveMaid:GiveTask(Nodes.GAME_STARTED:Connect(function(newGame: GameClass.Class)
        self:ConnectGame(newGame)
    end))
end

-- // EventData helpers stored under PlayerData.EventData[DataKey] as { Boss, QueueData }

function BossBountyEvent.GetDataKey(self: Class): string
    return self.EventInfo.DataKey
end

function BossBountyEvent.GetBounty(self: Class, playerClass: PlayerClasses.Class): {}?
    print("bounty", playerClass:Get({ "EventData", self:GetDataKey() }))
    return playerClass:Get({ "EventData", self:GetDataKey() })
end

function BossBountyEvent.HasBounty(self: Class, playerClass: PlayerClasses.Class): boolean
    local bounty = self:GetBounty(playerClass)
    if not bounty then
        return false
    end

    return bounty.Boss ~= nil and bounty.QueueData ~= nil
end

function BossBountyEvent.GetUnlockedStoryStages(self: Class, playerClass: PlayerClasses.Class): { {} }
    local unlockedStages = {}
    for _, stage in self.EventInfo:GetStoryStages() do
        local gamemode = stage.Gamemode
        local mapName = stage.MapName
        local actName = stage.ActName
        if not playerClass:HasMapUnlocked(gamemode, mapName) then
            continue
        end
        -- act unlocked on Normal or Hard counts
        local actUnlocked = playerClass:HasActUnlocked(gamemode, mapName, actName, "Normal")
            or playerClass:HasActUnlocked(gamemode, mapName, actName, "Hard")
        if not actUnlocked then
            continue
        end
        table.insert(unlockedStages, stage)
    end
    return unlockedStages
end

function BossBountyEvent.RollQueueData(self: Class, playerClass: PlayerClasses.Class): {}?
    local stages = self:GetUnlockedStoryStages(playerClass)
    if #stages == 0 then
        return nil -- nowhere unlocked
    end

    local rolledStage = stages[math.random(1, #stages)]
    return {
        MapName = rolledStage.MapName,
        ActName = rolledStage.ActName,
        Gamemode = rolledStage.Gamemode
    }
end

-- daily clear cap (TrackCounter) same idea as VillainHunt
function BossBountyEvent.ReachedClearLimit(self: Class, playerClass: PlayerClasses.Class): boolean
    return playerClass:ReachedCounterTracker(script.Name, self.EventInfo.LimitPerInterval)
end

function BossBountyEvent.SetBounty(self: Class, playerClass: PlayerClasses.Class, eventData: {})
    playerClass:ReconcileSet({ "EventData", self:GetDataKey() }, eventData)
end

function BossBountyEvent.ClearBounty(self: Class, playerClass: PlayerClasses.Class)
    playerClass:ReconcileSet({ "EventData", self:GetDataKey() }, {})
end

function BossBountyEvent.RollNewBounty(self: Class, playerClass: PlayerClasses.Class): {}?
    local queueData = self:RollQueueData(playerClass)
    if not queueData then
        return -- or ClearBounty / warn
    end

    local eventData = {
        Boss = self.EventInfo:RollBoss(),
        QueueData = queueData
    }
    self:SetBounty(playerClass, eventData)
    return eventData
end

-- free first roll. player must click Roll in the event UI to get a bounty
function BossBountyEvent.Request_Roll(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if not playerClass:Debounce("BossBountyRoll", 0.2) then
        playerClass:SendWarning(`Please wait before doing that again!`)
        return
    end

    if self:HasBounty(playerClass) then
        playerClass:SendWarning(`You already have a bounty!`)
        return
    end

    if self:ReachedClearLimit(playerClass) then
        playerClass:SendWarning(`You've reached your daily bounty limit!`)
        return
    end

    local eventData = self:RollNewBounty(playerClass)
    if not eventData then
        playerClass:SendWarning(`No unlocked Story stages available for a bounty!`)
    end
end

-- routed through the events class. Request_ACTION_NAME will automatically be called
function BossBountyEvent.Request_Reroll(self: Class, player: Player, isSkipping: boolean)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if not playerClass:Debounce("BossBountyReroll", 0.2) then
        playerClass:SendWarning(`Please wait before doing that again!`)
        return
    end

    if typeof(isSkipping) ~= "boolean" or nil then -- can't trust client input
        warn(`player {player.Name} sent an invalid reroll request`)
        return
    end

    if isSkipping == nil then
        isSkipping = false
    end

    local bounty = self:GetBounty(playerClass)
    local bossData = bounty and bounty.Boss
    if not bossData then
        playerClass:SendWarning(`You don't have a bounty to reroll!`)
        return
    end

    local difficulty = bossData.Difficulty or 1
    if not isSkipping and difficulty >= 3 then
        playerClass:SendWarning(`This bounty is too difficult to reroll!`)
        return
    end

    local cost = self.EventInfo.RerollCost or 0
    local source = { SourceType = "BossBountyReroll", SourceSku = self:GetDataKey() }
    if cost > 0 and not playerClass:TryRemoveItem("Gold", cost, source) then
        playerClass:SendWarning(`You need {cost} Gold to reroll this bounty!`)
        return
    end

    self:RollNewBounty(playerClass)
end

-- creates a bounty the first time keeps an existing one skips if daily limit hit
function BossBountyEvent.EnsureBounty(self: Class, player: Player): {}?
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if self:HasBounty(playerClass) then
        return self:GetBounty(playerClass)
    end

    if self:ReachedClearLimit(playerClass) then
        return
    end

    return self:RollNewBounty(playerClass)
end

-- owner cleared their bounty. bump daily count then roll next or clear if capped
function BossBountyEvent.OnBountyKilled(self: Class, player: Player, gameClass: GameClass.Class?)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    if self:ReachedClearLimit(playerClass) then
        return
    end

    local bounty = self:GetBounty(playerClass)
    local bossData = bounty and bounty.Boss
    local difficulty = bossData and bossData.Difficulty or 1

    print("on bounty killed!")
    local forceReplicateValue = true
    playerClass:IncrementStat(`{self.EventName}Bosses`, 1, forceReplicateValue)

    playerClass:AddCounterTracker(script.Name, self.EventInfo.ResetInterval, 1)
    playerClass:IncrementQuestObjective("BossBountyClear", 1, { Difficulty = difficulty })

    local difficultyInfo = self.EventInfo.Difficulties[difficulty]
    local rewards = difficultyInfo and difficultyInfo.Rewards
    if rewards then
        local gamePlayer = gameClass and gameClass:GetGamePlayer(player)
        if gamePlayer then
            for _, rewardEntry in rewards do
                gamePlayer:AddRewardDrop(rewardEntry)
            end
        else
            playerClass:TryRewardEntries(rewards, nil, nil, nil, self:GetRewardSource())
        end
    end

    if self:ReachedClearLimit(playerClass) then
        self:ClearBounty(playerClass)
        return
    end

    self:RollNewBounty(playerClass)
end

function BossBountyEvent.OnBountyFailed(self: Class, player: Player, remainingHealth: number, maxHealth: number)
    local playerClass = PlayerClasses[player]
    local eventData = playerClass:Get({ "EventData", self:GetDataKey() })
    if not eventData then
        return
    end

    eventData.Boss.Health = self.EventInfo:GetProgressFromGameHealth(eventData.Boss, remainingHealth, maxHealth)
    self:SetBounty(eventData)
end

-- // game spawn

function BossBountyEvent.ConnectGame(self: Class, gameClass: GameClass.Class)
    local gameParams = gameClass:GetParameters()
    print("connect game!")
    if not table.find(self.EventInfo.AvailableGamemodes, gameParams.Gamemode) then
        return
    end

    -- final wave only. once per wave in case WaveStarted retriggers
    local hasSpawnedForWave = {}
    gameClass.GameMaid:GiveTask(function()
        table.clear(hasSpawnedForWave)
    end)
    self.ActiveMaid:GiveTask(
        gameClass.WaveStarted:Connect(function(waveIndex: number) -- ANY wave started, not just first wave
            if waveIndex ~= gameClass:GetMaxWave() then
                return
            end
            if hasSpawnedForWave[waveIndex] then
                return
            end
            hasSpawnedForWave[waveIndex] = true

            -- small delay coz villainhunt does the same thing
            gameClass.GameMaid:GiveTask(gameClass.TimeManager:Delay(1, function()
                if not gameClass:IsActive() then
                    return
                end
                self:SpawnBountyBosses(gameClass, waveIndex)
            end))
        end)
    )
end

-- one bounty enemy per matching player (QueueData must match this Story stage)
function BossBountyEvent.SpawnBountyBosses(self: Class, gameClass: GameClass.Class, waveIndex: number)
    local gameParams = gameClass:GetParameters()
    local waveEnemies = gameClass:GetWaveEnemies(waveIndex)
    local sourceBatch = FindBossBatch(waveEnemies)
    local pathIndex = gameClass:GetEnemySpawnPath(sourceBatch)

    for player, gamePlayer in gameClass.GamePlayers do
        local playerClass = gamePlayer.PlayerClass
        if not playerClass then
            continue
        end
        -- player needs to claim the reward for this quest
        if self:ReachedClearLimit(playerClass) then
            continue
        end

        local bounty = self:GetBounty(playerClass)
        if not bounty or not bounty.Boss or not bounty.QueueData then
            continue
        end
        -- make sure player is running the same map, act, and gamemode as the bounty
        if not self.EventInfo:DoesQueueDataMatch(bounty.QueueData, gameParams) then
            continue
        end

        self:SpawnBountyBoss(gameClass, player, bounty.Boss, waveIndex, pathIndex, sourceBatch)
    end
end

function BossBountyEvent.SpawnBountyBoss(
    self: Class,
    gameClass: GameClass.Class,
    player: Player,
    bossData: {},
    waveIndex: number,
    pathIndex: number,
    sourceBatch: {}
)
    local modelName = bossData.ModelName
    local modelInfo = Information.Enemies.List[modelName] or {}
    local displayName = modelInfo.DisplayName

    -- keep the act's Boss type for tier lookup override model / mods / resistances from
    -- bounty
    local enemyType = sourceBatch.Type or "Boss 1"
    local batch = {
        Type = enemyType,
        Modifiers = bossData.Modifiers or {}
    }

    local maxHealth = self.EventInfo:GetBossMaxHealth(bossData)
    local enemy = gameClass:SpawnEnemy({
        Name = modelName,
        ModelName = modelName,
        DisplayName = displayName,
        Type = enemyType,
        BaseHealth = self.EventInfo.Difficulties[bossData.Difficulty].Health,
        Health = self.EventInfo:GetBossHealth(bossData), -- respects Boss.Health chip %
        MaxHealth = maxHealth,
        Speed = sourceBatch.Speed,
        Shield = sourceBatch.Shield,
        Modifiers = bossData.Modifiers or {},
        Resistances = bossData.Resistances or {},
        Batch = batch,
        PathIndex = pathIndex,
        Wave = waveIndex,
        DisabledBaseDamage = true -- villain hunt does this too. not killing bounty boss will not make you fail the mission
    })
    if not enemy then
        return
    end

    -- Enemy construction initializes at maximum health; restore the saved fraction.
    enemy:SetHealth(self.EventInfo:GetBossHealth(bossData))

    -- On base leak, save boss health progress
    gameClass.GameMaid:GiveTask(enemy.Destroyed:Connect(function()
        local remainingHealth = enemy:GetHealth()
        if remainingHealth > 0 then
            self:OnBountyFailed(player, remainingHealth, maxHealth)
        end
    end))

    -- Died only fires on kill not on base leak
    gameClass.GameMaid:GiveTask(enemy.Died:Connect(function()
        self:OnBountyKilled(player, gameClass)
    end))

    gameClass:SendGameWarning({
        Text = `{displayName} Bounty Appeared!`,
        SubText = `{player.Name}'s Boss Bounty has entered the stage!`,
        Duration = 5,
        UseOsTime = true
    })

    return enemy
end

return BossBountyEvent
