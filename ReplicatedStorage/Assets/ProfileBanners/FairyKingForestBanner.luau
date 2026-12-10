local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))

local Info = {}

Info.DisplayName = "Fairy King Forest Banner"
Info.Description = "Unlocked by clearing all Fairy King Forest acts on Hard difficulty."

Info.Type = "ProfileBanner"
Info.Rarity = "Mythic"

Info.Image = "rbxassetid://77519671577288"
Info.Gradient = Colors.Gradients.Pink

--

return Info
