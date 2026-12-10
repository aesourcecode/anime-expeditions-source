local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(Package:WaitForChild("Colors"))
local Images = require(Package:WaitForChild("Images"))

return {
    DisplayName = "Absolute Dream",
    Gradient = Colors.Gradients.EclipseCorruption,
    BackgroundImage = Images.Thumbnails.Summer2026,

    Gamemodes = {
        {
            QueueData = {
                Gamemode = "Story",
                MapName = "RedLake"
            },
            Reward = "GriffithSilver"
        },
        {
            QueueData = {
                Gamemode = "Raid",
                MapName = "HillOfSwords"
            },
            Reward = "GutsEVO"
        }
    },

    Summary = {},

    Features = {
        {
            Title = "Falcon's Eclipse",
            Subtitle = "Special Evolution",
            Description = {
                "Accept Falcon's NPC Quest in Crimson Shore Story map",
                "Eclipse randomly corrupts any Story map, adding an Eclipse Stage",
                "Collect enough Redeemed or Sacrificed Souls to evolve Falcon"
            }
        },
        {
            Title = "Who Am I?",
            Subtitle = "NEW Event",
            Description = {
                "Get Clues about a random unit",
                "From the clues, you have 3 tries to guess the Unit",
                "Earn random rewards when answered correctly!"
            }
        },
        {
            Title = "Golden Hour",
            Subtitle = "NEW Event",
            Description = {
                "A Random Story stage will turn Golden for a limited time!",
                "Golden Stage has increased difficulty and drops a Golden reward!"
            }
        },
        {
            Title = "Lost Shipment",
            Subtitle = "NEW Event",
            Description = {
                "Every now and then, a NPC will spawn around the lobby",
                "Upon starting his quest, a random crate will spawn around the lobby",
                "Pickup and return his crate to him, to receive rewards!"
            }
        },
        {
            Title = "Fishing",
            Subtitle = "NEW Fish",
            Description = {
                "New fish inside the Crimson Shore Story map!"
            }
        }
        -- { Title = "Quality of Life", Description = { "Trait Swapping (2nd Slot)",
        -- "Setting Presets", "Auto-Sell farms on last wave setting", "Item Inventory
        -- reorganized", "Accessories now equippable to player", "Accessory Inventory now
        -- expandable", "Lootbox/capsule auto sell settings", "Lootbox/capsule rates now
        -- viewable while opening", "Emotes now displayable on profile", "Auto Portal
        -- selection settings", "Auto Augment portal settings", "Many bug fixes!", }, },
        --[[
        ]]
    }
}
