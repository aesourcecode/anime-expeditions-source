local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))

local Info = {}

Info.DisplayName = "Flower Forest Banner"
Info.Description = "Unlocked by clearing all Flower Forest acts on Hard difficulty."

Info.Type = "ProfileBanner"
Info.Rarity = "Mythic"

Info.Image = "rbxassetid://140441285297204"
Info.Gradient = Colors.Gradients.BrightGreen

--

return Info
