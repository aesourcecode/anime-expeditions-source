local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(Package:WaitForChild("Colors"))

return {
    DisplayName = "Monster Clash",
    Gradient = Colors.Gradients.Kaiju,
    BackgroundImage = "rbxassetid://127813173854638",

    Gamemodes = {
        {
            QueueData = {
                Gamemode = "Event",
                MapName = "KaijuEvent",
                EventId = "KaijuEvent"
            },
            Reward = "Edward"
        }
    },

    Summary = {},
    Features = {
        {
            Title = "Monster Clash",
            Subtitle = "NEW Event Gamemode",
            Description = {
                "Battle monsters & homunculi across two crossing lanes",
                "Enemies merge into stronger monsters at the crossing",
                "Watch for burrowing monsters & spot Jealousy among your Units!",
                "Clear Monster Clash for a chance to open a Rift",
                "Defeat merged monsters to increase your Rift chance",
                "Event Quests, Shop, & Alchemist's Chests"
            }
        },
        {
            Title = "Monster Hunt",
            Subtitle = "NEW Hunt Event",
            Description = {
                "A new board of hunts appears every 6 hours",
                "Defeat merged monsters of different rarities in Monster Clash",
                "Complete rarer hunts for more event currency!"
            }
        },
        {
            Title = "The Ancient One",
            Subtitle = "NEW World Boss",
            Description = {
                "Challenge The Ancient One each hour (10-minute entry window)",
                "Dodge marked attacks & exploit the boss's weakness",
                "Defeat the boss for a chance to earn the Ancient One Mount!"
            }
        },
        {
            Title = "Auto Play",
            Subtitle = "New Improvements",
            Description = {
                "Custom placement areas instead of path following",
                "Multiple placement zones for each Unit slot",
                "Minimum & maximum placement waves",
                "Set when auto abilities start (used when ready)",
                "Share & import preset codes"
            }
        },
        {
            Title = "New Features",
            Description = {
                -- "In-game Surveys (feedback & suggestions)",
                "Fullscreen Avatar Editor",
                "Unit Stats (Damage, DPS, Kills, Assists, & Yen)",
                "Session Rewards across retries & auto rejoin",
                "Session totals reset when returning to the lobby",
                "Shops menu (search, favorites, & restock timers)",
                "Up to 8 custom lobby waypoints in the Areas menu",
                "Pin crafting & evolution recipes as objectives"
            }
        },
        {
            Title = "Quality of Life",
            Description = {
                "Shop 'Buy All' (select items & quantities)",
                "Stat Anvil collection & combined Stat Totals",
                "Stacked Upgrade Card counts & combined bonuses",
                "Drag to equip & unequip Units from the Hotbar",
                "Edit saved-team Units & Equipment",
                "Optional saved Equipment when loading teams",
                "Lock Auto Reroll (hold, release, then press to stop)",
                "Preview Expedition hire stats, traits, & Equipment",
                "Open player profiles from leaderboards",
                "Optional lobby Friend Markers",
                "Live Star Mission progress & limit warnings",
                "Pinned Objectives now viewable in the lobby",
                "Improved first-match placement & upgrade guide",
                "Skip Cutscene button",
                "Status effect icons on floating indicators",
                "Past Update Logs now show the correct events"
            }
        },
        {
            Title = "Optimizations",
            Description = {
                "Reduced menu, inventory, & Unit preview lag",
                "Optimized combat indicators & follower Units",
                "Smoother lootbox opening effects"
            }
        }
    }
}
