local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(Package:WaitForChild("Colors"))
local Images = require(Package:WaitForChild("Images"))

return {
    DisplayName = "Villain Invasion",
    Gradient = Colors.Gradients.BrightRed,
    BackgroundImage = Images.Thumbnails.Itachi,

    Gamemodes = {
        {
            QueueData = {
                MapName = "VillainInvasion",
                Gamemode = "VillainInvasion"
            },
            Reward = "ItachiEVO"
        }
    },

    Summary = {},

    Features = {
        {
            Title = "Villain Invasion",
            Subtitle = "Major Event",
            Description = {
                "Limited Villain Units, Equipment, Cosmetics",
                "Limited Event Banner",
                "Limited Event Map",
                "Event Battlepass",
                "Event Quests",
                "Event Shop"
            }
        },
        {
            Title = "Villain Hunt",
            Subtitle = "Loot Event",
            Description = {
                "Villain Bosses appear in non-competitive modes",
                "Defeat for Villain Chests",
                "Open Chests for Rerolls, Villain Coins, & more!",
                "Rare Chance for Exclusive Crow Skin!"
            }
        },
        {
            Title = "Bounty Board",
            Subtitle = "Quest Event",
            Description = {
                "Random Daily Quests",
                "Spend Gold to Reroll for Better Rewards!",
                "Receive Event Coins (for Rerolls, Sprites, & more!)"
            }
        },
        -- { Title = "New Features", Description = { }, },
        {
            Title = "Quality of Life",
            Description = {
                "Multi-Selection/Scrapping for Armory's 'Scrap Equipment'",
                "End update display for Global Tournaments",
                "Holding Auto-Upgrade keybind now matches mouse behavior",
                "Index 'Claim All' claims all categories at once",
                "Reworked 'Expedition' entry menu (mobile improvements)",
                "Areas menu 'Favoriting' feature to pin areas to top",
                "Events are now hidden after ending",
                "Add 'Leave Game' button to top left menu",
                "Added 'Accessories' tab to Item Inventory menu",
                "Added 'Right-Click to Unequip' to Accessory, Skin slots",
                "Fixed major issues like black screen, guild leaving, & more!",
                "Many bug fixes!"
            }
        }
    }
}
