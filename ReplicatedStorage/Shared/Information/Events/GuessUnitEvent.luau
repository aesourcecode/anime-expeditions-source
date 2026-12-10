local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 0,

    ProgressDisplay = "Progress",
    QuestCategories = { script.Name },

    ShopKey = "EventCoin",

    -- Styling
    DisplayName = "Guess That Unit!",
    Frame = "Ink",
    Layout = script.Name,
    Content = script.Name,
    Background = script.Name,

    -- Config
    ResetInterval = 24 * 60 * 60,
    Difficulties = {
        Normal = {
            Types = { "Unit" },
            Rounds = 4,
            RoundTime = 30,

            RetryCost = {
                { Asset = "Gold", Amount = 2500 }
            },
            Rewards = {
                { Asset = "EventCoin", Amount = 20 }
            },
            Priority = 1
        },
        Hard = {
            Types = { "Unit", "Skin", "Shiny" },
            Rounds = 6,
            RoundTime = 10,

            RetryCost = {
                { Asset = "Gold", Amount = 5000 }
            },
            Rewards = {
                { Asset = "EventCoin", Amount = 40 }
            },
            Priority = 2
        }
    },
    Schedule = {
        {
            StartUpdate = 1,
            EndUpdate = 2
        }
    },

    MapName = "Summer2026Event",
    Gradient = Colors.Gradients.BrightYellow,
    -- Unit = "Cell",

    Label = "Minigame Event",
    LayoutOrder = 1
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:IsDifficultyAvailable(playerData: {}, now: number?, difficulty: string): boolean
    local playerEventData = self:GetEventData(playerData) or {}
    local clearHistory = playerEventData.ClearHistory or {}
    local lastClearData = clearHistory[difficulty] or {}
    local lastClearTime = lastClearData.ClearTime or 0

    local now = now or os.time()
    local lastReset = now - (now % self.ResetInterval)
    return lastClearTime < lastReset
end

function Event:CanRetryDifficulty(playerData: {}, now: number?, difficulty: string): boolean
    local isDifficultyAvailable = self:IsDifficultyAvailable(playerData, now, difficulty)
    if isDifficultyAvailable then
        return false
    end

    local playerEventData = self:GetEventData(playerData) or {}
    local clearHistory = playerEventData.ClearHistory or {}
    local lastClearData = clearHistory[difficulty] or {}
    local isVictory = lastClearData.IsVictory or false
    return not isVictory
end

return Event
