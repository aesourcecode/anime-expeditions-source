local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(Package:WaitForChild("Colors"))
local Images = require(Package:WaitForChild("Images"))

return {
    DisplayName = "Official Release",
    Gradient = Colors.Gradients.BrightPurple,
    BackgroundImage = Images.Thumbnails.Yuta,

    Gamemodes = {
        {
            QueueData = {
                MapName = "SpiritCity",
                Gamemode = "Raid"
            },
            Reward = "KenpachiEVO"
        }
    },

    Summary = {},

    Features = {
        {
            Title = "Expeditions",
            Subtitle = "Major Gamemode",
            Description = {
                "Gather resources and build your own base",
                "Exclusive Payload gamemode"
            }
        },
        {
            Title = "Tournaments",
            Subtitle = "Competitive Gamemode",
            Description = {
                "Solo & Duo Tournaments",
                "Global Tournaments (Infinite Leaderboards)"
            }
        },
        {
            Title = "Quests & Achievements",
            Description = {
                "Daily & Weekly Quests",
                "Unit Trials (Evolution)",
                "Achievements"
            }
        },
        {
            Title = "Beginner's Path",
            Subtitle = "Starter Event",
            Description = {
                "Complete Guide Quests for rewards",
                "Guaranteed Farm & Mythic Units",
                "Exclusive Beginner Banner"
            }
        },
        {
            Title = "Battle Pass",
            Subtitle = "Season 1: Crimson",
            Description = {
                "Exclusive Crimson Unit",
                "Crimson AoE Indicator Color"
            }
        },
        {
            Title = "Guilds",
            Description = {
                "Create a guild and play with friends",
                "Customize your guild name, icon, color, and motto"
            }
        },
        {
            Title = "New Features",
            Description = {
                "Unit Showcase",
                "Custom AoE Indicator Colors",
                "Spectate Mode",
                "Sandbox Mode",
                "Music Shop",
                "Party Invitations",
                "Player Profiles",
                "Event Calendar"
            }
        },
        {
            Title = "Quality of Life",
            Description = {
                "Auto-Upgrade",
                "Unit Manager",
                "Right-Click Unequip",
                "Phantom Placement",
                "Access Inventory during matches"
            }
        }
    }
}
