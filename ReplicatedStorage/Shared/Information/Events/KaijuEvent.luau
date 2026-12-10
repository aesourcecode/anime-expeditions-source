local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    QuestCategories = { script.Name, `{script.Name}_Daily`, `{script.Name}_Weekly` },
    ShopKey = "KaijuEvent",

    QueueData = {
        Gamemode = "KaijuEvent",
        MapName = "KaijuEvent",
        Difficulty = "Hard",
        MaxPlayers = 4
    },

    -- Menu bindings. Set these to the final asset IDs when event content is added.
    -- Capsule falls back to the first Lootbox in this event's shop. No prices, rates,
    -- reset rules, or evolution mechanics are invented by the UI.
    MenuConfig = {
        Assets = {
            Capsule = "KaijuCapsule",
            Edward = "Edward",
            Alphonse = "Alphonse",
            Duo = "EdwardAlphonseEVO",
            EdwardItem = "EdwardEVOItem",
            AlphonseItem = "AlphonseEVOItem"
        },
        -- Preview model names may be bound before their obtainable assets are released.
        PreviewModels = {
            Kafka = "Kafka",
            Shopkeeper = "Kafka",
            Edward = "Edward",
            Alphonse = "Alphonse",
            Duo = "EdwardAlphonseEVO"
            -- Edward, Alphonse, Duo, EdwardItem, and AlphonseItem can use separate model
            -- names. Otherwise their configured Assets above are loaded through
            -- AssetModel.
        },
        EvolutionQuestCategories = { "IneptStone" }
    },

    -- Styling
    DisplayName = "Monster Clash",
    Frame = "Ink",
    Layout = script.Name,

    Content = script.Name,
    Background = script.Name,
    Descriptions = {
        [1] = {
            Text = "Battle Monsters and Homunculi! Earn event currency and collect Alchemist's Chests."
        }
    },

    Schedule = {
        {
            StartUpdate = 3.5,
            EndUpdate = 5
        }
    },

    Gradient = Colors.Gradients.Kaiju,
    Label = "Battle Event",
    MapName = "KaijuEvent",

    LayoutOrder = 10
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
