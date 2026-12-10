local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(Package:WaitForChild("Colors"))

local BACKGROUND_IMAGE = ""

return {
    DisplayName = "Hallows Eve",
    Gradient = Colors.Gradients.Halloween,
    BackgroundImage = BACKGROUND_IMAGE,

    Gamemodes = {
        {
            QueueData = {
                Gamemode = "SoulFurnace",
                MapName = "SoulFurnace",
                Difficulty = "Hard"
            },
            Reward = "Perona"
        }
    },

    Summary = {},
    Features = {
        {
            Title = "Soul Furnace",
            Subtitle = "NEW Halloween Gamemode",
            Description = {
                "Hold back endless waves with up to 4 players",
                "Collect souls from defeated enemies to fuel the Forge",
                "Forge boosts, random Units, Pumpkin Armor & more",
                "Raise the furnace's Heat for tougher waves & more Candy Corn",
                "Heat breakthroughs unlock new recipes, paths & Minibosses",
                "Summon the final boss, Hallows Eve, for bonus Candy Corn!",
                "Forge Equipment for Princess, Dead Melody, First Blade, Atom & Impaler"
            }
        },
        {
            Title = "Trick or Treat",
            Subtitle = "NEW Lobby Event",
            Description = {
                "Ethereal doors appear along the lobby walls",
                "Knock for a Treat of Candy Corn, or get pulled into a Trick with a preset team!"
            }
        },
        {
            Title = "Halloween Shop",
            Description = {
                "Spend Candy Corn on limited Halloween rewards"
            }
        },
        {
            Title = "Creator Spotlight",
            Subtitle = "Featuring Duckiez",
            Description = {
                "5 rubber duckies hidden on every Story, Raid, Boss Rush & Rift map",
                "Listen for the quack to track them down",
                "Find them all to claim your rewards!"
            }
        }
    }
}
