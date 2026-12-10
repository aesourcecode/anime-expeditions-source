local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))

return {
    Name = "Tournaments",
    Dialogue = "What would you like to open?",
    ActionText = "Open Menu",
    Gradient = Colors.Gradients.Tournament,
    Username = Players.LocalPlayer.Name,

    Choices = {
        {
            Choice = "Tournaments",
            Actions = {
                {
                    Action = "ViewGamemode",
                    Arguments = { "Tournament" }
                }
            }
        },
        {
            Choice = "Global Tournaments",
            Actions = {
                {
                    Action = "ViewGamemode",
                    Arguments = { "GlobalTournament" }
                }
            }
        }
    }
}
