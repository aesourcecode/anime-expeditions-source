local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))

return {
    Name = "Stat Potential",
    Dialogue = "What would you like to open?",
    ActionText = "Open Menu",
    Gradient = Colors.Gradients.StatReroll,
    Username = Players.LocalPlayer.Name,

    Choices = {
        {
            Choice = "Stat Reroll",
            Actions = {
                {
                    Action = "ToggleMenu",
                    Arguments = { "StatReroll", true }
                }
            }
        },
        {
            Choice = "Stat Transfer",
            Actions = {
                {
                    Action = "ToggleMenu",
                    Arguments = { "StatTransfer", true }
                }
            }
        }
    }
}
