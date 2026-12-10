local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))

return {
    Name = "Shiny Units",
    Dialogue = "What would you like to open?",
    ActionText = "Open Menu",
    Gradient = Colors.Gradients.Exclusive,
    Username = Players.LocalPlayer.Name,

    Choices = {
        {
            Choice = "Shiny Normalizer",
            Actions = {
                {
                    Action = "ToggleMenu",
                    Arguments = { "ShinyNormalizer", true }
                }
            }
        },
        {
            Choice = "Shiny Transfer",
            Actions = {
                {
                    Action = "ToggleMenu",
                    Arguments = { "ShinyTransfer", true }
                }
            }
        }
    }
}
