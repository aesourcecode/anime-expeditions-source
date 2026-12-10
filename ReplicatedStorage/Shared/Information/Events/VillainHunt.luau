local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage.FusionPackage.Colors)
local BaseEvent = require(script.Parent.BaseBossHunt)

local Event = table.clone(BaseEvent)
Event.DataKey = script.Name

Event.ProgressText = "Today's Defeated Villains:"
Event.PossibleBosses = { "Crow (Boss)", "Cursed Immortal (Boss)", "Dark Mage (Boss)", "Razorjaw (Boss)" }

Event.LootboxAsset = "VillainChest"
Event.Descriptions[1].Item = Event.LootboxAsset

Event.DisplayName = "Villain Hunt"
Event.Background = "VillainInvasion"
Event.Layout = script.Name
Event.MapName = "VillainInvasion"
Event.Gradient = Colors.Gradients.BrightRed
Event.FeaturedAsset = { Asset = "ItachiVillain" }

Event.BossRewards = {
    { Asset = Event.LootboxAsset, Amount = 5 }
}
Event.Milestones = {
    [10] = {
        { Asset = Event.LootboxAsset, Amount = 5 },
        { Asset = "EventCoin", Amount = 10 }
    },
    [20] = {
        { Asset = Event.LootboxAsset, Amount = 10 },
        { Asset = "EventCoin", Amount = 10 }
    },
    [30] = {
        { Asset = Event.LootboxAsset, Amount = 15 },
        { Asset = "EventCoin", Amount = 20 }
    },
    [40] = {
        { Asset = Event.LootboxAsset, Amount = 20 },
        { Asset = "EventCoin", Amount = 20 }
    },
    [50] = {
        { Asset = Event.LootboxAsset, Amount = 25 },
        { Asset = "EventCoin", Amount = 30 }
    },
    [60] = {
        { Asset = Event.LootboxAsset, Amount = 30 },
        { Asset = "EventCoin", Amount = 30 }
    },
    [70] = {
        { Asset = Event.LootboxAsset, Amount = 35 },
        { Asset = "EventCoin", Amount = 40 }
    },
    [80] = {
        { Asset = Event.LootboxAsset, Amount = 40 },
        { Asset = "EventCoin", Amount = 40 }
    },
    [90] = {
        { Asset = Event.LootboxAsset, Amount = 45 },
        { Asset = "EventCoin", Amount = 50 }
    },
    [100] = {
        { Asset = Event.LootboxAsset, Amount = 50 },
        { Asset = "EventCoin", Amount = 50 }
    }
}

return Event
