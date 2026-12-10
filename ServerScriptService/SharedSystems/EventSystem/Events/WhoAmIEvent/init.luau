local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local UnitHints = require(script.UnitHints)
local Utils = require(ReplicatedStorage.Shared.Utils)

local WhoAmIEvent = {}
WhoAmIEvent.__index = WhoAmIEvent

type WhoAmIEvent = typeof(setmetatable(
    {} :: {
        ResponseCallbacks: { [Player]: (...any) -> ...any }
    },
    WhoAmIEvent
))
export type Class = WhoAmIEvent & EventClass.Class

function WhoAmIEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, WhoAmIEvent) :: Class
    setmetatable(WhoAmIEvent, EventClass)

    self.ResponseCallbacks = {}

    -- Clean up active games
    self.Maid:GiveTask(Players.PlayerRemoving:Connect(function(player: Player, reason: Enum.PlayerExitReason)
        self.ActiveMaid[player] = nil
    end))

    return self
end

function WhoAmIEvent.GetPossibleUnits(self: Class, player: Player): { string }
    local playerClass = PlayerClasses[player]
    local completedUnits = playerClass:Get({ "EventData", self.EventInfo.DataKey, "CompletedUnits" }) or {}
    local possibleUnits = TableUtils.Keys(UnitHints)
    local output = TableUtils.Filter(possibleUnits, function(unitName: string)
        return not completedUnits[unitName]
    end)

    -- If no possible units left, reset pool
    if #output <= 0 then
        self:ResetUnitCompletions(player)
        output = possibleUnits
    end

    return output
end

function WhoAmIEvent.SaveAttempt(self: Class, player: Player, now: number?, isVictory: boolean?): number
    local playerClass = PlayerClasses[player]
    local now: number = now or os.time()

    playerClass:ReconcileSet({ "EventData", self.EventInfo.DataKey, "ClearHistory" }, {
        IsVictory = isVictory,
        ClearTime = now
    })
    return now
end

function WhoAmIEvent.SaveUnitCompletion(self: Class, player: Player, unitName: string)
    local playerClass = PlayerClasses[player]
    playerClass:ReconcileSet({ "EventData", self.EventInfo.DataKey, "CompletedUnits", unitName }, true)
end

function WhoAmIEvent.ResetUnitCompletions(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    playerClass:ReconcileSet({ "EventData", self.EventInfo.DataKey, "CompletedUnits" }, nil)
end

function WhoAmIEvent.AddVictoryRewards(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    playerClass:IncrementStat(self.EventName, 1)
    playerClass:AddRewardEntries(self.EventInfo.Rewards, false, true, false, self:GetRewardSource())
end

function WhoAmIEvent.StartGame(self: Class, player: Player): ({ string }, { string })
    local playerClass = PlayerClasses[player]
    local isAvailable = self.EventInfo:IsAvailable(playerClass.Replica.Data, os.time())
    if not isAvailable then
        return
    end

    local possibleUnits = self:GetPossibleUnits(player)
    if #possibleUnits <= 0 then
        return
    end

    local gameMaid = Maid.new()
    self.ActiveMaid[player] = gameMaid

    local randomUnit = possibleUnits[math.random(#possibleUnits)]
    local gameState = {
        StartTime = os.clock(),
        GuessCount = 0,
        GuessHistory = {},
        LastGuess = nil,
        CorrectGuess = randomUnit
    }

    -- print('random unit', randomUnit)
    local roundTime = self.EventInfo.RoundTime
    local roundCount = self.EventInfo.Rounds
    local attemptTime = self:SaveAttempt(player)

    -- Player Response - string = guess, nil = forfeit
    self.ResponseCallbacks[player] = function(guessedUnit: unknown)
        if not playerClass:Debounce("WhoAmIGuess", 1) then
            return
        end
        assert(guessedUnit == nil or Utils:VerifyString(guessedUnit), `invalid guessedUnit {guessedUnit}`)
        if guessedUnit and gameState.GuessHistory[guessedUnit] then
            return
        end
        if gameState.GuessCount >= roundCount then
            return
        end

        gameState.GuessCount += 1

        if guessedUnit ~= nil then
            gameState.GuessHistory[guessedUnit] = true
            gameState.LastGuess = guessedUnit
        end
        if gameState.GuessCount == roundCount or guessedUnit == gameState.CorrectGuess then
            return gameState.CorrectGuess
        end
    end
    gameMaid:GiveTask(function()
        self.ResponseCallbacks[player] = nil
    end)

    -- Game Thread
    gameMaid:GiveTask(task.spawn(function()
        repeat
            task.wait()
        until gameState.GuessCount >= roundCount
            or os.clock() >= gameState.StartTime + (roundTime * roundCount) + 5
            or gameState.LastGuess == gameState.CorrectGuess

        local isVictory = gameState.LastGuess == gameState.CorrectGuess
        if isVictory then
            self:SaveAttempt(player, attemptTime, isVictory)
            self:SaveUnitCompletion(player, gameState.CorrectGuess)
            self:AddVictoryRewards(player)
        end
        playerClass:IncrementQuestObjective("WhoAmI", 1, {
            IsVictory = isVictory,
            AssetRarity = Information:GetAssetRarity(gameState.CorrectGuess)
        })
        task.spawn(gameMaid.Destroy, gameMaid)
    end))

    return possibleUnits, UnitHints[randomUnit]
end

function WhoAmIEvent.Request_StartGame(self: Class, player: Player)
    return self:StartGame(player)
end

function WhoAmIEvent.Request_Guess(self: Class, player: Player, response: unknown)
    if not self.ResponseCallbacks[player] then
        return
    end

    return self.ResponseCallbacks[player](response)
end

function WhoAmIEvent.Request_Retry(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    local canRetry = self.EventInfo:CanRetry(playerClass.Replica.Data, os.time())
    if not canRetry then
        playerClass:SendWarning("You can't retry right now!")
        return
    end

    local hasAssets = playerClass:HasRecipe({ Requirements = self.EventInfo.RetryCost })
    if not hasAssets then
        playerClass:SendWarning("You don't have enough to retry!")
        return
    end

    local success = playerClass:TryRemoveRequirements(self.EventInfo.RetryCost, nil, self:GetRewardSource())
    if not success then
        playerClass:SendWarning("Unable to retry...")
        return
    end

    playerClass:ReconcileSet({ "EventData", self.EventInfo.DataKey, "ClearHistory" }, nil)
end

return WhoAmIEvent
