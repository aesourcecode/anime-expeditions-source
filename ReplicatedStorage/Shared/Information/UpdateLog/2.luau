local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(Package:WaitForChild("Colors"))
local Images = require(Package:WaitForChild("Images"))

return {
    DisplayName = "Summer Siege",
    Gradient = Colors.Gradients.SummerBlue,
    BackgroundImage = Images.Thumbnails.Summer2026,

    Gamemodes = {
        {
            QueueData = {
                Gamemode = "Event",
                MapName = "Summer2026Event",
                EventId = "Summer2026Event"
            },
            Reward = "Sinbad"
        },
        {
            QueueData = {
                Gamemode = "Portal",
                PortalData = {
                    Asset = "EnelPortal"
                }
            },
            Reward = "Enel"
        }
    },

    Summary = {},

    Features = {
        {
            Title = "Portals",
            Subtitle = "NEW Gamemode",
            Description = {
                "Battle through 5 Portal tiers for unit equipment & materials",
                "Craft & defeat Secret Portal to obtain a Secret Unit",
                "Augment to increase difficulty, reward chances, pity progress",
                "Sky Ruins Portal permanently obtainable"
            }
        },
        {
            Title = "Tidal Siege",
            Subtitle = "NEW Event Gamemode",
            Description = {
                "Fish up in-game units, traits, equipment, & more!",
                "Clear infinite waves to earn Sand Dollars for event shop rewards!",
                "Open Summer Capsules to obtain limited Units & Skins!",
                "Obtain Mythic unit [Sharkfang] from activating [Sharktooth Conch]",
                "Earn materials to craft Sovereign's Secret Portal!"
            }
        },
        {
            Title = "Fishing",
            Subtitle = "NEW Event Mechanic",
            Description = {
                "Fish in different maps, unlock new rods, and fill out your index",
                "Progress through 6 Event Ranks to increase your rewards",
                "Earn special event titles for reaching each rank",
                "Keep fishing to earn milestone rewards"
            }
        },
        {
            Title = "Phoenix Spotlight",
            Subtitle = "NEW Creator Spotlight",
            Description = {
                "Purchase random units & challenge infinite waves!",
                "Merge units to grow stronger & survive as long as possible"
            }
        },
        {
            Title = "Quality of Life",
            Description = {
                "Trait Swapping (2nd Slot)",
                "Setting Presets",
                "Auto-Sell farms on last wave setting",
                "Item Inventory reorganized",
                "Accessories now equippable to player",
                "Accessory Inventory now expandable",
                "Lootbox/capsule auto sell settings",
                "Lootbox/capsule rates now viewable while opening",
                "Emotes now displayable on profile",
                "Auto Portal selection settings",
                "Auto Augment portal settings",
                "Many bug fixes!"
            }
        }
        --[[
        ]]
    }
}
