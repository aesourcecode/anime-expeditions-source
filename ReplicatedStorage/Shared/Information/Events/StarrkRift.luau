local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.Base)

local Event = {
    DataKey = script.Name,
    ShopKey = "RiftShop",
    DisplayName = "Demonic Rift",
    MapName = "StarrkRift",

    Permanent = true,

    SpawnInterval = 60 * 60,
    ActiveDuration = 15 * 60,
    StartDuration = 60,
    FullPartyStartDuration = 10,
    FullPartyCount = 4,
    -- Information.TutorialHUD.Reveal key: lobby and pocket rifts stay hidden until the
    -- tutorial reaches it.
    TutorialReveal = "Rifts",

    GateReferenceYen = 1000,
    GateBaseSeconds = 20,
    GateMinSeconds = 2,
    GateMaxSeconds = 30,
    GateSpawnInterval = 2,
    GateZoneRadius = 12,
    GateHealthMultiplier = 1,
    GateExpireSeconds = 30,
    GateWaves = { 5, 10, 15, 20 },

    Descriptions = {
        [1] = {
            Text = "A rift opens in the lobby at the start of every hour and accepts players for 15 minutes."
        },
        [2] = {
            Text = "The Demonic Rift is 25 waves for up to 4 players. You can clear it twice each hour."
        },
        [3] = {
            Text = "Gates open extra paths. Defeat the gate or let it expire, then clear the enemies it spawned."
        }
    },
    Effects = {
        [1] = {
            Text = "Clears award Rift Coins and Demonic Rift Coins. Spend them in the Demonic Rift Shop."
        },
        [2] = {
            Text = "A clear can drop Wolf and Wolf's equipment."
        }
    },
    RewardPreview = {
        { Asset = "Gold", Amount = 100 },
        { Asset = "Gem", Amount = 100 },
        { Asset = "RiftCoin", Amount = { 45, 75 } },
        { Asset = "StarrkRiftCoin", Amount = { 45, 75 } },
        { Asset = "StarrkEquipment", Chance = 10 },
        { Asset = "Starrk", Chance = 4 }
    },

    Unit = "Starrk",
    Gradient = Colors.Gradients.DarkPurple,
    Label = "Hourly Rift",
    LayoutOrder = -200,

    Schedule = {
        {
            StartUpdate = 4
        }
    }
}

Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
