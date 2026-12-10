local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",

    QuestCategories = { script.Name },
    ShopKey = "SummerShop",

    Actions = {
        [1] = {
            Text = "Fishing Menu",
            Action = "ToggleMenu",
            Gradient = Colors.Gradients.Blue,
            Arguments = { "Fishing", true }
        }
    },

    FishBeforeStationaryEnemyIsActive = 5, -- fish before stationary enemy is active

    MaxPlayers = 4,
    QueueData = {
        EventId = "Summer2026Event",
        Gamemode = "Event",
        MapName = "Summer2026Event",
        -- ActName = "Act 1",
        Difficulty = "Hard"
    },

    -- Styling
    DisplayName = "Tidal Siege",
    Frame = "DarkWater",
    Layout = script.Name,
    Content = script.Name,
    Background = script.Name,
    Descriptions = {
        [1] = {
            Text = "Fish up useful items & allies, and prepare for massive hordes that strike from both sides.",
            Item = "SummerCurrency"
        },
        [2] = {
            Text = "Brave deeper waves to earn Summer rewards, raise your Fishing Rank, and discover increasingly valuable catches.",
            Item = "Fish5"
        }
    },

    Schedule = {
        {
            StartUpdate = 2,
            EndUpdate = 4
        }
    },

    Gradient = Colors.Gradients.SummerBlue,
    Label = "Summer Event",
    MapName = "Summer2026Event",
    LayoutOrder = 5
}
Event.__index = BaseEvent
setmetatable(Event, Event)

-- function Event.VerifyPartyCanMatchmake(players: { Player }): (boolean, string?) --if
-- Summer2026Event remains in "Event" category, maxplayers will be 1 automatically, no
-- need to check again local ServerStorage = game:GetService("ServerStorage") local
-- PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

--  for _, player in players do local playerClass = PlayerClasses[player] if not
--  playerClass or not playerClass:GetEquippedFishingRod() then return false,
--  `{player.DisplayName} must equip a Fishing Rod!` end end return true end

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
