local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(Package:WaitForChild("Colors"))
local Images = require(Package:WaitForChild("Images"))

return {
    DisplayName = "Endless Hellflame",
    Gradient = Colors.Gradients.Quests,
    BackgroundImage = Images.Thumbnails.FireForce,

    Gamemodes = {
        {
            QueueData = {
                Gamemode = "Story",
                MapName = "FlamingMonastery"
            },
            Reward = "Sho"
        },
        {
            QueueData = {
                Gamemode = "BossRush",
                MapName = "BeniBossRush"
            },
            Reward = "Benimaru"
        }
    },

    Summary = {},

    Features = {
        {
            Title = "Devil's Request",
            Subtitle = "Special Obtainment",
            Description = {
                "Accept Devil's NPC Quest in Flaming Monastery Story Map",
                "Randomly affects any Story Map, adding an Infernal Stage",
                "Collect Torn Pages from the Infernal Stage to obtain Fallen Angel"
            }
        },
        {
            Title = "Infernal Hunt",
            Subtitle = "NEW Event",
            Description = {
                "Defeat roaming bosses that appear in non-competitive stages",
                "Build progress toward milestone rewards and earn Infernal Chests!"
            }
        },
        {
            Title = "Boss Rush",
            Subtitle = "NEW Gamemode",
            Description = {
                "Defeat gates of boss waves to release the final boss",
                "Claim buffs to help defeat the final boss",
                "Earn Infernal Dust to summon for the new Secret on the new Banner"
            }
        },
        {
            Title = "Portals",
            Subtitle = "New Improvements",
            Description = {
                "Tier 1-4 Portals now guarantee a tier-up upon completion",
                "This does not apply to Tier 5 Portals upgrading into a Secret Portal",
                "New Portal drops from Flaming Monastery Infinite"
            }
        },
        {
            Title = "Mastery Stage",
            Subtitle = "NEW Stage",
            Description = {
                "Complete the new Mastery Stage to earn new Unit Equipment"
            }
        },
        {
            Title = "Infernals",
            Subtitle = "NEW Mechanic",
            Description = {
                "Encounter Infernals in Boss Rush and Infernal Stages",
                "Infernals randomly spawn across the map and target your Units",
                "Interact with them before they reach your Units to prevent them from stunning!"
            }
        }
    }
}
