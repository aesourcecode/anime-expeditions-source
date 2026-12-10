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

    -- Text
    Summary = {
        "Extra Feature 1",
        "Extra Feature 2",
        "Extra Feature 3",
        "Extra Feature 4",
        "Extra Feature 5"
    },
    Features = {
        {
            Title = "Test Feature #1",
            Subtitle = "This is a subtitle!",
            Description = {
                "This is a test feature!",
                "Wow how cool!"
            }
        },
        {
            Title = "Test Feature #2",
            Subtitle = "This is a subtitle!",
            Description = {
                "This is a test feature!",
                "Wow how cool!"
            }
        },
        {
            Title = "Test Feature #3",
            Subtitle = "This is a subtitle!",
            Description = {
                "This is a test feature!",
                "Wow how cool!"
            }
        },
        {
            Title = "Test Feature #4",
            Subtitle = "This is a subtitle!",
            Description = {
                "This is a test feature!",
                "Wow how cool!"
            }
        },
        {
            Title = "Test Feature #5",
            Subtitle = "This is a subtitle!",
            Description = {
                "This is a test feature!",
                "Wow how cool!"
            }
        }
    }
}
