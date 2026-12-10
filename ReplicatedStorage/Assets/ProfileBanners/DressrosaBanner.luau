local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))

local Info = {}

Info.DisplayName = "Dressrosa Banner"
Info.Description = "Unlocked by clearing all Rose Kingdom acts on Hard difficulty."

Info.Type = "ProfileBanner"
Info.Rarity = "Mythic"

Info.Image = "rbxassetid://113094225287477"
Info.Gradient = Colors.Gradients.Yellow

--

return Info
