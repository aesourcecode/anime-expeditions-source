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

    -- Config
    Rounds = 3,
    RoundTime = 30,
    ResetInterval = 1 * 60 * 60,
    Rewards = {
        { Asset = "WhoAmIReward", Amount = 1 }
    },
    RetryCost = {
        { Asset = "Gold", Amount = 2500 }
    },
    Schedule = {},

    -- Styling
    DisplayName = "Who Am I?",
    Frame = "PixelGradient",
    Layout = script.Name,
    Content = script.Name,
    Background = script.Name,

    Descriptions = {
        [1] = {
            Text = "The shadows conceal familiar faces! Uncover a series of mysterious units through three cryptic hints and enter the correct answer to claim Hourly Rewards!",
            Item = "WhoAmIReward"
        }
    },
    RewardPreview = {
        { Asset = "WhoAmIReward" }
    },

    MapName = "Summer2026Event",
    Gradient = Colors.Gradients.BrightBlue,
    Unit = "Template",

    Label = "Minigame Event",
    LayoutOrder = 1
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:IsAvailable(playerData: {}, now: number?): boolean
    local playerEventData = self:GetEventData(playerData) or {}
    local lastClearData = playerEventData.ClearHistory or {}
    local lastClearTime = lastClearData.ClearTime or 0

    local now = now or os.time()
    local lastReset = now - (now % self.ResetInterval)
    return lastClearTime < lastReset
end

function Event:CanRetry(playerData: {}, now: number?): boolean
    local isDifficultyAvailable = self:IsAvailable(playerData, now)
    if isDifficultyAvailable then
        return false
    end

    local playerEventData = self:GetEventData(playerData) or {}
    local lastClearData = playerEventData.ClearHistory or {}
    local isVictory = lastClearData.IsVictory or false
    return not isVictory
end

return Event
