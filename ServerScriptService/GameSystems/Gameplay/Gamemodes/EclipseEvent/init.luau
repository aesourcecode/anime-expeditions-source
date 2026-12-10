local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local EventInformation = require(ReplicatedStorage.Shared.Information.Events.EclipseEvent)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local CardSelectorClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.CardSelectorClass)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)

local EclipseEventCards = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo.Cards.EclipseEvent)
local GameUpgradeSystem = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameUpgradeClass)
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

local BaseGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Infinite)

local EclipseEvent = {}
EclipseEvent.__index = EclipseEvent

type EclipseEvent = typeof(setmetatable({} :: {}, EclipseEvent))

export type Class = EclipseEvent & GameClass.Class

type ProgressionType = "Redemption" | "Sacrifice" | "Neutral"

const PROMPT_CARDS_PER_WAVE = 5
const PROMPT_BOSS_PER_WAVE = 10
const MAX_PROGRESS = 100

const CARD_DEFAULT_METER_GAIN = 10
const BOSS_METER_GAIN = 10

const BOSS_SOUL_GAIN = 10 -- shards

function EclipseEvent.new(params: GameClass.Parameters?): Class
    local self = setmetatable(
        BaseGamemode.new(TableUtils.Merge(params, {
            MapName = EventInformation:GetTaggedMap(os.time())
        })) :: any,
        EclipseEvent
    ) :: Class
    setmetatable(EclipseEvent, BaseGamemode)

    print("running eclipse event gamemode")

    self.GameUpgrades = GameUpgradeSystem.new({ GameClass = self })
    self:ResetProgression()
    self:UpdateMapData()

    self.GameCreated:Connect(function()
        self.HasSpawnedMainBoss = false
        self.SkipNextCardPrompt = false
        self.ExtraSoulGain = 0
        self:ResetProgression()
        self.GameUpgrades:Reset()

        for _, gamePlayer in self.GamePlayers do
            gamePlayer.HotbarClass:Reset()
        end

        self.CardSelector = CardSelectorClass.new({
            SelectionAmount = 1,
            VoteTime = 25,
            VotePercentage = 0.60
        })
        self.PlayerGroup:AddReplica(self.CardSelector.Replica)
        self.GameMaid:GiveTask(self.CardSelector)
    end)

    self.WaveStarted:Connect(function()
        self:OnWaveStarted()
    end)

    -- Add progress to ProgressionType when picking a card
    self.Maid:GiveTask(self.GameUpgrades.CardApplied:Connect(function(cardKey, cardData)
        local progressType = cardData.Sets and cardData.Sets[1]

        if progressType == "Neutral" and cardData.SoulGain then
            self.ExtraSoulGain += cardData.SoulGain
        end

        if not progressType or not self:IsProgressType(progressType) then
            return
        end

        local gain = cardData.MeterGain or CARD_DEFAULT_METER_GAIN
        self:IncrementProgressionType(progressType, gain)
    end))

    -- Add progression when defeating correlated bosses
    self.Maid:GiveTask(self.EnemyKilled:Connect(function(_killer, enemy)
        if not enemy or not next(enemy) then
            return
        end

        if enemy:HasTag("EclipseEventRegular") then
            local progressType = self:GetMajorityProgressType()
            self:IncrementProgressionType(progressType, BOSS_METER_GAIN)
        end

        if enemy:HasTag("RedemptionShard") or enemy:HasTag("SacrificeShard") then
            local shardType = enemy:HasTag("RedemptionShard") and "RedemptionGriffithShard" or "SacrificeGriffithShard"
            local soulAmount = self.ExtraSoulGain or 0

            for player, gamePlayer in self.GamePlayers do
                -- Grant shard
                gamePlayer:AddRewardDrop({
                    Asset = shardType,
                    Amount = BOSS_SOUL_GAIN + soulAmount
                }, {
                    SourceType = Enum.AnalyticsEconomyTransactionType.Gameplay,
                    SourceSku = script.Name
                })
            end
        end
    end))

    return self
end

function EclipseEvent.UpdateScaling(self: Class, parameters: GameClass.Parameters?)
    local parameters = table.clone(parameters or self:GetParameters())
    parameters.Gamemode = "Infinite"
    parameters.Type = "EclipseEvent"
    GameClass.UpdateScaling(self, parameters)
end

function EclipseEvent.UpdateMapData(self: Class, parameters: GameClass.Parameters?)
    local parameters = table.clone(parameters or self:GetParameters())
    parameters.Gamemode = "Infinite"
    parameters.Type = "EclipseEvent"
    return BaseGamemode.UpdateMapData(self, parameters)
end

function EclipseEvent.ModifyEnemySpawnInfo(self: Class, info: EnemyClass.EnemyInfo): EnemyClass.EnemyInfo
    local modifiers = info.Modifiers or {}

    local removeModifiers = { "Greed" }
    for _, modifier in removeModifiers do
        local index = table.find(modifiers, modifier)
        if index then
            table.remove(modifiers, index)
        end
    end

    info.Modifiers = modifiers

    return info
end

function EclipseEvent.ModifySummonInfo(self: Class, enemyInfo: EnemyClass.EnemyInfo)
    local owner = enemyInfo.Owner
    local summonHPMulti = self.GameUpgrades:GetCalculatedStat("SummonHealth", 100, owner) / 100
    local health = enemyInfo.Health or enemyInfo.MaxHealth
    local maxHealth = enemyInfo.MaxHealth or enemyInfo.Health

    enemyInfo.Health = health * summonHPMulti
    enemyInfo.MaxHealth = maxHealth * summonHPMulti
    return enemyInfo
end

-- Progression
function EclipseEvent.IsProgressType(self: Class, progressType: ProgressionType?): boolean
    return (progressType == "Sacrifice" or progressType == "Redemption")
end

function EclipseEvent.GetProgressionType(self: Class, progressionType: ProgressionType): number
    return self.Replica.Data[progressionType] or 0
end

function EclipseEvent.SetProgressionType(self: Class, progressionType: ProgressionType, amount: number)
    self.Replica:Set({ progressionType }, amount)
end

function EclipseEvent.IncrementProgressionType(self: Class, progressionType: ProgressionType, amount: number)
    if not self:IsActive() then
        return
    end
    local current = self:GetProgressionType(progressionType)
    local maxProgress = self:GetMaxProgress()

    local newProgress = math.min(current + amount, maxProgress)
    self.Replica:Set({ progressionType }, newProgress)

    if newProgress == maxProgress and not self.HasSpawnedMainBoss then
        self:SpawnBoss()
    end
end

function EclipseEvent.GetMaxProgress(self: Class): number
    return self.Replica.Data.MaxProgress or MAX_PROGRESS
end

function EclipseEvent.ResetProgression(self: Class)
    self:SetProgressionType("Redemption", 0)
    self:SetProgressionType("Sacrifice", 0)
    self.Replica:Set({ "MaxProgress" }, MAX_PROGRESS)
end

function EclipseEvent.GetMajorityProgressType(self: Class): ProgressionType
    local redemption = self:GetProgressionType("Redemption")
    local sacrifice = self:GetProgressionType("Sacrifice")
    if redemption > sacrifice then
        return "Redemption"
    elseif sacrifice > redemption then
        return "Sacrifice"
    end
    return "Redemption"
end

function EclipseEvent.OnWaveStarted(self: Class)
    local currentWave = self:GetWave()
    if currentWave <= 0 then
        return
    end

    -- Prompt Cards
    if currentWave % PROMPT_CARDS_PER_WAVE == 0 then
        if self.SkipNextCardPrompt then
            self.SkipNextCardPrompt = false
        else
            task.defer(function()
                self:PromptCards()
            end)
        end
    end

    -- Spawn Boss
    if currentWave % PROMPT_BOSS_PER_WAVE == 0 then
        self:SpawnRegularBoss()
    end
end

function EclipseEvent.PromptCards(self: Class)
    local pool = self:GetCardPool()
    if not pool or #pool <= 0 then
        return
    end

    local cardDisplayPool = {}
    for i, key in pool do
        cardDisplayPool[i] = GameUpgradesInfo:GetCard(key)
    end

    local selected = self.CardSelector:PromptSelection(self:GetPlayers(), {
        Title = `Pick Card`,
        Text = "Select a card!",
        Cards = cardDisplayPool,
        VotePercentage = 0.60
    })
    if not selected then
        return
    end

    for _, index in selected do
        local cardData = self.GameUpgrades:ApplyCard(pool[index])
        self.CardSelector:AddCard(cardData)
    end
end

function EclipseEvent.SpawnRegularBoss(self: Class)
    local enemyType = "Boss 1"
    local batch = { Type = enemyType }
    local waveIndex = self:GetWave()
    local enemyHealth = self:GetEnemyHealth(batch, waveIndex)
    local healthScaling = self:GetHealthScaling(waveIndex)
    local modelName = self:GetModelNameFromType(enemyType)
    local enemyTypeInfo = self:GetEnemyInfoFromType(enemyType)
    local path = self:GetEnemySpawnPath(batch)

    local displayName = self:GetEnemyNameFromType(enemyType)
    local progressType = self:GetMajorityProgressType()
    local parameters = {
        Name = `{progressType} {displayName}`, -- Replace when real enemy model
        ModelName = modelName, -- Replace when real enemy model
        Type = enemyType,
        Health = enemyHealth * healthScaling,
        Speed = batch.Speed,
        Shield = batch.Shield,
        Modifiers = batch.Modifiers or enemyTypeInfo.Modifiers or {},
        Mechanics = enemyTypeInfo.Mechanics,
        PathIndex = path,
        Batch = batch,
        Wave = waveIndex,
        Tags = { "EclipseEventRegular" }
    }
    return self:SpawnEnemy(parameters)
end

function EclipseEvent.SpawnBoss(self: Class)
    if self.HasSpawnedMainBoss then
        return
    end
    self.HasSpawnedMainBoss = true

    local enemyType = "Boss 1"
    local batch = { Type = enemyType }
    local waveIndex = self:GetWave()
    local enemyHealth = self:GetEnemyHealth(batch, waveIndex)
    local healthScaling = self:GetHealthScaling(waveIndex)
    local modelName = self:GetModelNameFromType(enemyType)
    local enemyTypeInfo = self:GetEnemyInfoFromType(enemyType)
    local path = self:GetEnemySpawnPath(batch)

    local progressType = self:GetMajorityProgressType()

    self:SendGameWarning({
        Text = `{progressType}!`,
        SubText = "Beware of what is coming..",
        Duration = 4,
        UseOsTime = true
    })

    local displayName = self:GetEnemyNameFromType(enemyType)
    local parameters = {
        Name = `{progressType} {displayName}`, -- Replace when real enemy model
        ModelName = modelName, -- REPLACE HERE TOO
        Type = enemyType,
        Health = enemyHealth * healthScaling,
        Speed = batch.Speed,
        Shield = batch.Shield,
        Modifiers = batch.Modifiers or enemyTypeInfo.Modifiers or {},
        Mechanics = enemyTypeInfo.Mechanics,
        PathIndex = path,
        Batch = batch,
        Wave = waveIndex,
        Tags = { `{progressType}Shard` }
    }

    local newEnemy = self:SpawnEnemy(parameters)
    self:BreakGameLoop()
    return newEnemy
end

-- Pick 1 of each progression type cards
function EclipseEvent.GetCardPool(self: Class, amount: number?, excludedKeys: {}?): { string }
    local excludeKeys = self.GameUpgrades:GetExcludedCardKeys(excludedKeys)

    local pool = {}
    for _, progressionType in { "Redemption", "Sacrifice", "Neutral" } do
        local candidates = {}
        for key, info in EclipseEventCards do
            if table.find(info.Sets, progressionType) then
                table.insert(candidates, key)
            end
        end

        local rolled = self.GameUpgrades:RollFromPool(candidates, 1, excludeKeys)
        local picked = rolled and rolled[1]
        if picked then
            table.insert(pool, picked)
            excludeKeys[picked] = true
        end
    end

    return pool
end

return EclipseEvent
