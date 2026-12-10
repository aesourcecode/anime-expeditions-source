local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))

local Info = {}

Info.DisplayName = "Spirit City Banner"
Info.Description = "Unlocked by clearing all 'Spirit City' acts"

Info.Type = "ProfileBanner"
Info.Rarity = "Mythic"

Info.Image = "rbxassetid://132747321333717"
Info.Gradient = Colors.Gradients.Cyan

--

return Info
