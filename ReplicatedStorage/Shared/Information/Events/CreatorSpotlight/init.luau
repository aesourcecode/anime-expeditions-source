local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Remaining",
    QuestCategories = { script.Name },
    Layout = script.Name,
    Content = "Duckiez",
    Background = "ShenronEvent",
    Frame = "Arcade",
    ShopKey = "EventCoin",
    -- Actions = { [1] = { Text = "Event Stage", Action = "TeleportArea", Arguments =
    -- {"Summon"}, }, },

    -- Creator Info (5.0: Duckiez; previous creators are archived as nested modules)
    UserId = 5575481229, -- Ruberduckiez
    CreatorName = "Duckiez",

    -- Duck hunt: 5 per eligible map, placed in a "Duckiez" folder inside each map model
    Duckiez = {
        PerMap = 5,
        Goal = 60,
        Gamemodes = { "Story", "Infinite", "Mastery", "Raid", "BossRush", "Rift", "HalloweenTrick" }, --HalloweenTrick is basically story
        PickupRange = 16,
        QuackInterval = 9,
        QuackRandomnessSec = 2,
        QuackRange = 40
    },

    -- Styling
    DisplayName = "Creator Spotlight",
    Descriptions = {
        [1] = {
            Text = "Duckiez has hidden 5 rubber duckies on every Story, Raid, Boss Rush and Rift map. Listen for the quack, find them all and claim your rewards!",
            Item = "EventCoin"
        }
    },

    Schedule = {
        -- { StartUpdate = 5, EndUpdate = 6, },
    },

    HotbarInfo = {},

    MapName = "SchoolGrounds",
    ModelRotation = 0.25,
    Gradient = Colors.Gradients.Yellow,
    Label = "Update Event",
    LayoutOrder = 11
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:GetRandomUnitCost(purchaseCount: number)
    const BASE_PRICE = 300
    const START_RATE = 1.18
    const END_RATE = 1.05
    const DECAY = 0.12
    const ROUND_TO = 50

    local function getRate(n)
        return END_RATE + (START_RATE - END_RATE) * math.exp(-DECAY * n)
    end

    local price = BASE_PRICE
    for i = 0, purchaseCount - 1 do
        price = price * getRate(i)
    end
    return math.floor(price / ROUND_TO + 0.5) * ROUND_TO
end

function Event:GetRarityChances()
    return {
        Rare = 0.25,
        Epic = 0.225,
        Legendary = 0.2,
        Mythic = 0.15,
        Exclusive = 0.125,
        Secret = 0.05
    }
end

return Event
