local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local LootPlan = require(ReplicatedStorage.Shared.LootPlan)
local Elements = require(script.Parent.Parent.Elements)
local Expeditions = require(script.Parent.Parent.Expeditions)
local EnemyModifiers = require(script.Parent.Parent.EnemyModifiers)
local Maps = require(script.Parent.Parent.Maps)
local BaseEvent = require(script.Parent.QuestBase)

-- shape of PlayerData.EventData.BossBountyEvent Health is remaining fraction (1 = full
-- 0.5 = half) persists across runs
export type BossData = {
    Difficulty: number,
    Health: number,

    ModelName: string,
    Resistances: { [string]: number },
    Modifiers: { string }
}

-- stage the player must run for this bounty
export type QueueData = {
    MapName: string,
    ActName: string,
    Gamemode: string
}

export type EventData = {
    Boss: BossData,
    QueueData: QueueData
}

local function GetPossibleModifiers(): { string }
    local newT = {}
    for _, modifierName in Expeditions.RandomModifierList do
        if string.find(string.lower(modifierName), "regen") then
            continue
        end
        table.insert(newT, modifierName)
    end
    return newT
end

local Event = {
    DataKey = script.Name, -- EventData key + TrackCounter key
    Version = 0,

    ProgressDisplay = "Progress",
    QuestCategories = { script.Name },
    ShopKey = "EventCoin",

    -- config
    LimitPerInterval = 5, -- clears per ResetInterval
    ResetInterval = 24 * 60 * 60,
    RerollCost = 5_000,

    MinDifficulty = 1,
    MaxDifficulty = 3, -- must match Difficulties keys
    MinModifierCount = 1,
    MaxModifierCount = 2,
    AvailableGamemodes = { "Story" },
    ModelSourceMap = "WestCity", -- models only from this Story map's EnemyTypes

    MapBlacklist = {},

    Difficulties = {
        [1] = {
            Health = 100_000,
            Weight = 60,
            Rewards = {
                { Asset = "TraitReroll", Amount = 1 },
                { Asset = "EventCoin", Amount = 10 }
            }
        },
        [2] = {
            Health = 300_000,
            Weight = 30,
            Rewards = {
                { Asset = "TraitReroll", Amount = 2 },
                { Asset = "StatReroll", Amount = 1 },
                { Asset = "EquipmentReroll", Amount = 1 },
                { Asset = "EventCoin", Amount = 20 }
            }
        },
        [3] = {
            Health = 1_000_000,
            Weight = 10,
            Rewards = {
                { Asset = "TraitReroll", Amount = 4 },
                { Asset = "StatReroll", Amount = 2 },
                { Asset = "EquipmentReroll", Amount = 2 },
                { Asset = "EventCoin", Amount = 30 }
            }
        }
    },

    -- only roll from these ig
    PossibleModifiers = GetPossibleModifiers(),

    -- same ranges Challenges use when rolling resistances
    ResistanceValues = {
        Element = {
            Positive = { 15, 100 },
            Negative = { 15, 65 }
        },
        PhysicalMagical = {
            Positive = { 55, 75 },
            Negative = { 15, 35 }
        }
    },

    -- styling
    DisplayName = "Boss Bounty",
    Frame = "Ink",
    Layout = script.Name,
    Content = script.Name,
    Background = "ShenronEvent",

    Descriptions = {
        [1] = {
            Text = "A new set of bounties appears on your board each day, with rarer contracts offering tougher objectives and better rewards. Spend Gold to reroll a bounty’s rarity and objectives!"
        }
    },

    Schedule = {
        {
            StartUpdate = 1,
            EndUpdate = 2
        }
    },

    MapName = "WestCity",
    Gradient = Colors.Gradients.BrightGreen,
    Label = "Bounty Event",
    HideQuests = true,
    LayoutOrder = 1
}
Event.__index = BaseEvent
setmetatable(Event, Event)

local CachedModelsByDifficulty: { [number]: { string } }? = nil

local DifficultyEnemyPrefixes = {
    [1] = "Basic",
    [2] = "Elite",
    [3] = "Boss"
}

-- some waves nest batches walk them the same way GameClass.SpawnBatch does
local function BatchHasBoss(batch: any): boolean
    if typeof(batch) ~= "table" then
        return false
    end

    if batch[1] and type(batch[1]) == "table" then
        for _, nestedBatch in batch do
            if BatchHasBoss(nestedBatch) then
                return true
            end
        end
        return false
    end

    local enemyType = batch.Type
    return typeof(enemyType) == "string" and string.sub(enemyType, 1, 4) == "Boss"
end

local function ActHasBoss(actData: { Waves: {} }): boolean
    local waves = actData.Waves or {}
    for _, wave in waves do
        if typeof(wave) ~= "table" then
            continue
        end
        for _, batch in wave do
            if BatchHasBoss(batch) then
                return true
            end
        end
    end
    return false
end

local function GetRandomRange(random: Random, range: { number }): number
    return random:NextInteger(range[1], range[2])
end

local function GetPositiveNegativePair(
    random: Random,
    config: { Positive: { number }, Negative: { number } }
): (number, number)
    local positive = GetRandomRange(random, config.Positive)
    local negative = -GetRandomRange(random, config.Negative)

    -- randomly swap which side is the resist vs weakness
    if random:NextInteger(0, 1) == 0 then
        return positive, negative
    end
    return negative, positive
end

function Event:GetBossData(playerData: {}?): BossData?
    local eventData = self:GetEventData(playerData) or {}
    return eventData.Boss
end

function Event:GetQueueData(playerData: {}?): QueueData?
    local eventData = self:GetEventData(playerData) or {}
    return eventData.QueueData
end

-- used server-side to decide if this player's bounty belongs in the current game
function Event:DoesQueueDataMatch(bountyQueueData: QueueData?, gameParams: {}?): boolean
    if not bountyQueueData or not gameParams then
        return false
    end

    return bountyQueueData.MapName == gameParams.MapName
        and bountyQueueData.ActName == gameParams.ActName
        and bountyQueueData.Gamemode == gameParams.Gamemode
end

function Event:GetBossMaxHealth(bossData: BossData): number
    local difficulty = bossData.Difficulty
    local modifiers = bossData.Modifiers
    local maxHealth = self.Difficulties[difficulty].Health
    local totalMulti = 0

    for _, enemyModifier in modifiers do
        local modifierInfo = EnemyModifiers.List[enemyModifier] or {}
        local healthMultiplier = modifierInfo.HealthMulti or 0
        totalMulti += healthMultiplier / 100
    end
    return math.round(maxHealth * (1 + totalMulti))
end

-- absolute HP to spawn with given remaining Health fraction
function Event:GetBossHealth(bossData: BossData): number
    local maxHealth = self:GetBossMaxHealth(bossData)
    local healthProgress = bossData.Health or 1
    return math.round(maxHealth * healthProgress)
end

-- convert live enemy HP back into Boss.Health (ceil to nearest %)
function Event:GetProgressFromGameHealth(bossData: BossData, gameHealth: number, maxGameHealth: number): number
    local healthProgress = math.ceil(gameHealth / maxGameHealth * 100) / 100 / 100
    return healthProgress
end

-- story acts that have a Boss wave built once from Maps
function Event:GetStoryStages(): { QueueData }
    local output = {}

    for _, gamemode in self.AvailableGamemodes do
        for _, mapName in Maps:GetOrderedMaps(gamemode) do
            for _, actName in Maps:GetOrderedActs(gamemode, mapName) do
                table.insert(output, {
                    MapName = mapName,
                    ActName = actName,
                    Gamemode = gamemode
                })
            end
        end
    end
    return output
end

-- west city models by bounty difficulty: 1 Basic, 2 Elite, 3 Boss
function Event:GetModelsForDifficulty(difficulty: number): { string }
    if CachedModelsByDifficulty and CachedModelsByDifficulty[difficulty] then
        return CachedModelsByDifficulty[difficulty]
    end

    CachedModelsByDifficulty = CachedModelsByDifficulty or {}

    local prefix = DifficultyEnemyPrefixes[difficulty]
    if not prefix then
        CachedModelsByDifficulty[difficulty] = {}
        return CachedModelsByDifficulty[difficulty]
    end

    local models = {}
    local usedModels = {}
    local mapData = Maps:GetMapData(self.AvailableGamemode, self.ModelSourceMap)
    local enemyTypes = mapData and mapData.EnemyTypes or {}

    for enemyType, enemyTypeInfo in enemyTypes do
        if typeof(enemyType) ~= "string" or string.sub(enemyType, 1, #prefix) ~= prefix then
            continue
        end

        local modelName = enemyTypeInfo.ModelName
        if typeof(modelName) ~= "string" or usedModels[modelName] then
            continue
        end

        usedModels[modelName] = true
        table.insert(models, modelName)
    end

    CachedModelsByDifficulty[difficulty] = models
    return models
end

function Event:RollDifficulty(random: Random?): number
    local lootPlan = LootPlan.newSingle()

    for difficulty, info in self.Difficulties do
        lootPlan:AddLoot(difficulty, info.Weight)
    end
    local rolledDifficulty = lootPlan:GetRandomLoot()
    return rolledDifficulty
end

function Event:RollModelName(difficulty: number, random: Random?): string
    local random = random or Random.new()
    local models = self:GetModelsForDifficulty(difficulty)
    return models[random:NextInteger(1, #models)]
end

function Event:RollModifiers(random: Random?): { string }
    local random = random or Random.new()
    local modifierCount = random:NextInteger(self.MinModifierCount, self.MaxModifierCount)
    return EnemyModifiers:GetRandomFromPool(modifierCount, self.PossibleModifiers, random:NextNumber() * 1e9)
end

-- physical/magical pair + two random elements (one resist one weakness each pair)
function Event:RollResistances(random: Random?): { [string]: number }
    local random = random or Random.new()
    local resistanceValues = self.ResistanceValues
    local twoElements = Elements:GetRandomUniqueElements(2, nil, nil, nil, random)
    local physicalValue, magicalValue = GetPositiveNegativePair(random, resistanceValues.PhysicalMagical)
    local element1Value, element2Value = GetPositiveNegativePair(random, resistanceValues.Element)

    return {
        Physical = physicalValue,
        Magical = magicalValue,
        [twoElements[1]] = element1Value,
        [twoElements[2]] = element2Value
    }
end

function Event:RollBoss(random: Random?): BossData
    local random = random or Random.new()
    local difficulty = self:RollDifficulty(random)
    return {
        Difficulty = difficulty,
        Health = 1,
        ModelName = self:RollModelName(difficulty, random),
        Resistances = self:RollResistances(random),
        Modifiers = self:RollModifiers(random)
    }
end

-- ui progress = clears today (TrackCounter) not quest claims
function Event:GetProgress(playerData: {}?): number
    local trackCounter = playerData and playerData.TrackCounter
    local counterData = trackCounter and trackCounter[self.DataKey] or {}
    return counterData.Count or 0
end

function Event:GetMaxProgress(playerData: {}?): number
    return self.LimitPerInterval
end

return Event
