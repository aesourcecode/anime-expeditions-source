local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(Package:WaitForChild("Colors"))

local BACKGROUND_IMAGE = ""

return {
    DisplayName = "Hollow Ascension",
    Gradient = Colors.Gradients.Dark,
    BackgroundImage = BACKGROUND_IMAGE,

    Gamemodes = {
        {
            QueueData = {
                Gamemode = "Story",
                MapName = "HuecoMundo",
                ActName = "Act 1"
            },
            Reward = "IchigoVasto"
        }
    },

    Summary = {},
    Features = {
        {
            Title = "Rifts",
            Subtitle = "NEW Gamemode",
            Description = {
                "Hourly lobby Rifts (15-minute entry window)",
                "25 waves, up to 4 players & 2 clears per player each hour",
                "Close Demonic Rift gates by sending placed Units into them",
                "Earn Rift Coins & Demonic Rift Coins for their shops",
                "Clear the Demonic Rift for a chance at Wolf & Demonic Pistols!",
                "Purchase Pocket Rifts to open your own",
                "Prayer Stone: guaranteed Unit on your next Rift clear"
            }
        },
        {
            Title = "New Story World",
            Subtitle = "Story, Infinity & Mastery",
            Description = {
                "New enemies, bosses, Star Missions & Equipment",
                "Collect Crumbling Fragments from enemies in Act 3"
            }
        },
        {
            Title = "Spirit City Raid",
            Subtitle = "NEW Raid Segment",
            Description = {
                "Use a Crumbling Fragment to unlock the fourth segment",
                "Defeat Reaper & reinforcements for a chance to earn:",
                "Wish Jewel (Traitor evolution) & Reaper (Released)"
            }
        },
        {
            Title = "4th Gate",
            Subtitle = "Special Evolution",
            Description = {
                "Buy from the Demonic Rift Shop & activate in your inventory",
                "Clear all three stages in the separate 4th Gate mode",
                "Battle Black Heart & his Revived/Shiny forms",
                "Earn Protector's Mask to evolve Reaper (Released)!",
                "The host's active Gate must match the stage",
                "Each player needs an active Gate to earn its reward",
                "Losses keep your Gate active"
            }
        },
        {
            Title = "Moonblade Trial",
            Subtitle = "NEW Equipment Trial",
            Description = {
                "Try Reaper (Frenzied) & earn the Inept Moonblade",
                "Combine it with Spirit of the Moonblade",
                "Craft the Awakened Moonblade & keep existing stat rolls!"
            }
        },
        {
            Title = "Oni's Nature Trial",
            Subtitle = "NEW Equipment Trial",
            Description = {
                "Requires 8th Sword (Berserk)",
                "Try the Oni's Nature against 15 Armored & Speedy waves",
                "Clear the trial to earn the Inept Oni's Nature",
                "Combine it with Hair Bells to craft the Oni's Nature",
                "Keep Hair Bells' stat rolls; the added stat gets a new roll"
            }
        },
        {
            Title = "Black Heart Evolution",
            Subtitle = "Special Evolution",
            Description = {
                "Collect Spear Fragments from the new Story world",
                "Craft Dark Wings with 12 fragments",
                "Evolve Black Heart into Black Heart (Revived)!"
            }
        },
        {
            Title = "New Battlepass Season",
            Description = {
                "New reward tracks featuring Emerald Fist & his Shiny!"
            }
        }
    }
}
