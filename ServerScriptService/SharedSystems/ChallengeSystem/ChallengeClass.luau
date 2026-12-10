-- // Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

-- // Directories
local Shared = ReplicatedStorage.Shared
local ServerModules = ServerStorage.Modules

-- // Modules
local FusionUtils = require(ReplicatedStorage.FusionPackage.Utils)
local Information = require(Shared.Information)
local ChallengeInfo = Information.ChallengeInfo
local MaidModule = require("@packages/Maid")
local PlayerClasses = require(ServerModules.PlayerClasses)

-- // Replica
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local ReplicaToken = ReplicaService.Token("ChallengeData")

-- // Constants
local _INITIAL_TIME = 1764149190
local _MAX_GAME_MODIFIERS = 2

local ActiveClass: Class = nil
local Challenges = {}
Challenges.__index = Challenges

-- // Types
export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        SavedSeeds: { [string]: { [string]: number }? },
        Maid: MaidModule.Class,
        SubscribedPlayers: { Leaderboard: {}, Season: {} }
    },
    Challenges
))

function Challenges.Get(): Class
    if not ActiveClass then
        local self = setmetatable({
            Replica = ReplicaService.New({
                Token = ReplicaToken,
                Data = {}
            }),

            SavedSeeds = {},

            -- Maid
            Maid = MaidModule.new()
        }, Challenges)

        -- Update thread
        local updateThread = task.spawn(function()
            while true do
                self:Refresh()
                task.wait(1)
            end
        end)
        self.Maid:Add(updateThread)

        self.Replica:Replicate()
        ActiveClass = self
    end

    return ActiveClass
end

function Challenges.GetSeed(self: Class, duration: number, offset: number?)
    return math.floor(os.time() / duration) + (offset or 0)
end

function Challenges.GetSavedSeed(self: Class, challengeType: string, challengeIndex: string): number?
    return self.SavedSeeds[challengeType] and self.SavedSeeds[challengeType][tostring(challengeIndex)]
end

function Challenges.SaveSeed(self: Class, challengeType: string, challengeIndex: string, seed: number)
    if not self.SavedSeeds[challengeType] then
        self.SavedSeeds[challengeType] = {}
    end
    self.SavedSeeds[challengeType][tostring(challengeIndex)] = seed
end

local function GetRandomRange(random: Random, range: { number })
    return random:NextInteger(range[1], range[2])
end

local function GetPositiveNegativePair(random: Random, config)
    local positive = GetRandomRange(random, config.Positive)
    local negative = -GetRandomRange(random, config.Negative)

    if random:NextInteger(0, 1) == 0 then
        return positive, negative
    else
        return negative, positive
    end
end

function Challenges.GetResistances(self: Class, challengeType: string, seed: number?)
    local random = Random.new(seed)
    local challengeInfo = Information.ChallengeInfo.Info[challengeType] or {}
    local resistanceValues = ChallengeInfo.Resistances or ChallengeInfo.DefaultResistances
    if not resistanceValues or not next(resistanceValues) then
        return {}
    end

    local twoElements = Information.Elements:GetRandomUniqueElements(2, nil, nil, seed)
    local physicalValue, magicalValue = GetPositiveNegativePair(random, resistanceValues.PhysicalMagical)
    local element1Value, element2Value = GetPositiveNegativePair(random, resistanceValues.Element)

    return {
        Physical = physicalValue,
        Magical = magicalValue,
        [twoElements[1]] = element1Value,
        [twoElements[2]] = element2Value
    }
end

function Challenges.Refresh(self: Class): ()
    for challengeType, info in Information.ChallengeInfo.Info do
        local possibleModifiers =
            Information.GameModifiers:GetBlacklistedPool(Information.ChallengeInfo.ModifierBlacklist)
        local newData = {}
        local mapBlacklist = {}

        for i = 1, info.Amount do
            local seed = self:GetSeed(info.RefreshTime, i)
            local random = Random.new(seed)

            local savedSeed = self:GetSavedSeed(challengeType, i)
            if savedSeed == seed then
                continue
            end

            local mapName = Information.Maps:GetRandomMap("Story", seed, mapBlacklist)
            local availableActs = Information.Maps:GetOrderedActs("Story", mapName)
            if #availableActs == 0 then
                warn(`No available Story acts for challenge map {mapName}`)
                continue
            end

            local actIndex = random:NextInteger(1, #availableActs)
            local actName = availableActs[actIndex]

            -- REPRO START: FORCE HOLLOW DESERT ACT 5 if challengeType == "Regular" and i ==
            -- 1 then mapName = "HuecoMundo" actIndex = 3 end

            -- actName = Information.Maps:GetActName("Story", mapName, actIndex) REPRO END

            local challengeData = {
                MapName = mapName,
                ActName = actName,
                Difficulty = "Hard",
                Modifiers = Information.GameModifiers:GetRandomWithValue(info.MaxModifiers, possibleModifiers, seed)
            }

            table.insert(newData, challengeData)
            table.insert(mapBlacklist, challengeData.MapName)
            self:SaveSeed(challengeType, i, seed)
        end

        if not newData or not next(newData) then
            continue
        end
        self.Replica:Set({ challengeType }, newData)
    end
end

function Challenges.IsChallengeTypeAvailable(self: Class, player: Player, challengeType: string): boolean
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local clearHistory = playerClass:Get({ "ChallengeData", "ClearHistory", challengeType }) or {}
    local dailyHistory = playerClass:Get({ "ChallengeData", "DailyClearHistory", challengeType }) or {}
    return ChallengeInfo:IsChallengeTypeAvailable(clearHistory, dailyHistory, challengeType)
end

function Challenges.CanAttempt(
    self: Class,
    player: Player,
    challengeType: string,
    challengeIndex: number,
    startTime: number?,
    ignoreMsg: boolean?
): boolean
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local clearHistory = playerClass:Get({ "ChallengeData", "ClearHistory", challengeType }) or {}
    local dailyClearHistory = playerClass:Get({ "ChallengeData", "DailyClearHistory", challengeType }) or {}

    if not ChallengeInfo:VerifyChallengeType(challengeType) then
        playerClass:SendWarning("Invalid challenge type!")
        return false
    end

    if not ChallengeInfo:VerifyChallengeIndex(challengeType, challengeIndex) then
        playerClass:SendWarning("Invalid challenge index!")
        return false
    end

    local isAvailable, reason =
        ChallengeInfo:IsChallengeAvailable(clearHistory, dailyClearHistory, challengeType, challengeIndex, startTime)
    if not isAvailable and not ignoreMsg then
        if reason == "Challenge" then
            local remainingTime = Information.ChallengeInfo:GetRemainingTimeFromType(challengeType)
            local formattedTime = FusionUtils.formatTime(remainingTime)
            playerClass:SendWarning(`You've already completed this challenge! (Available in {formattedTime})`)
        elseif reason == "ChallengeType" then
            playerClass:SendWarning(`You can't attempt any more challenges of this type!`)
        end
    end
    return isAvailable
end

function Challenges.SaveAttempt(
    self: Class,
    player: Player,
    challengeType: string,
    challengeIndex: number,
    joinTime: number?
): ()
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local typeInfo = ChallengeInfo.Info[challengeType]
    local challengeKey = tostring(challengeIndex)
    local attemptTime = joinTime or os.time()
    playerClass:ReconcileSet({ "ChallengeData", "ClearHistory", challengeType, challengeKey }, attemptTime)

    -- Daily Limit
    if typeInfo.DailyLimit then
        Challenges:IncrementDailyLimit(player, challengeType, challengeIndex, joinTime)
    end
end

function Challenges.IncrementDailyLimit(
    self: Class,
    player: Player,
    challengeType: string,
    challengeIndex: number,
    joinTime: number?
): ()
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local typeInfo = ChallengeInfo.Info[challengeType]
    local challengeKey = if typeInfo.IsDailyLimitShared then "Shared" else tostring(challengeIndex)
    local attemptTime = joinTime or os.time()

    -- Store under daily challenge reset key to track daily resets
    local currentKey = ChallengeInfo:GetResetKey(attemptTime, "Daily")
    local dailyHistory = playerClass:Get({ "ChallengeData", "DailyClearHistory", challengeType, challengeKey }) or {}
    local attemptCount = dailyHistory[currentKey] or 0
    playerClass:ReconcileSet(
        { "ChallengeData", "DailyClearHistory", challengeType, challengeKey, currentKey },
        attemptCount + 1
    )

    -- Clear old daily attempts
    for resetKey in dailyHistory do
        if resetKey ~= currentKey then
            playerClass:Set({ "ChallengeData", "DailyClearHistory", challengeType, challengeKey, resetKey }, nil)
        end
    end
end

return Challenges
