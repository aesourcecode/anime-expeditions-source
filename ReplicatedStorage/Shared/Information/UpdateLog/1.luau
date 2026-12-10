local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(Package:WaitForChild("Colors"))
local Images = require(Package:WaitForChild("Images"))

return {
    DisplayName = "Warriors Saga",
    Gradient = Colors.Gradients.BrightGreen,
    BackgroundImage = Images.Thumbnails.Frieren,

    Gamemodes = {
        {
            QueueData = {
                MapName = "WestCity",
                Gamemode = "Story"
            },
            Reward = "GohanEVO"
        }
    },

    Summary = {},

    Features = {
        {
            Title = "Tower",
            Subtitle = "NEW Gamemode",
            Description = {
                "Endless Floors & Random Resistances",
                "Traits & Traitless Mode",
                "Exclusive Seasonal Unit & Milestones",
                "Seasonal Leaderboards (Shiny, Skin, Title)"
            }
        },
        {
            Title = "East Town Map",
            Subtitle = "NEW Story, Infinite, Mastery",
            Description = {
                "2 NEW Quest NPCs",
                "Complete NPC Questline for NEW Secret"
            }
        },
        {
            Title = "Expedition Expansion",
            Subtitle = "NEW Map, Features",
            Description = {
                "New Map: West City Expedition",
                "New Node Type: Encounter",
                "New Building Material & Upgrades",
                "New Payload Skin Feature",
                "MASTRR Event Refreshed"
            }
        },
        {
            Title = "Auto Play",
            Subtitle = "QoL Feature",
            Description = {
                "Auto Place Units",
                "General + Per-Slot Settings",
                "Save & Load Presets"
            }
        },
        {
            Title = "Dragon's Wish",
            Subtitle = "Wish Event",
            Description = {
                "Daily Event Quests & Rewards",
                "Exclusive Wish Dragon Mount",
                "Receive FREE Unbound Trait, Event Coins, & more!"
            }
        },
        {
            Title = "Boss Bounty",
            Subtitle = "Bounty Event",
            Description = {
                "Randomized Daily Bosses",
                "Random Stage, Difficulty, Resistances, Modifiers",
                "Spend Gold to Reroll for Better Rewards!",
                "Receive Event Coins, Rerolls, & more!"
            }
        },
        {
            Title = "Guess That Unit!",
            Subtitle = "Minigame Event",
            Description = {
                "Daily Minigame",
                "Normal & Hard Difficulty",
                "Receive Event Coins!"
            }
        }
        -- { Title = "New Features", Description = { }, }, { Title = "Quality of Life",
        -- Description = { }, },
    }
}
