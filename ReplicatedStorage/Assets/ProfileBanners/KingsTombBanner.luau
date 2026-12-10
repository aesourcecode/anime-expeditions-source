local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))

local Info = {}

Info.DisplayName = "Kings Tomb Banner"
Info.Description = "Unlocked by clearing all King's Tomb acts on Hard difficulty."

Info.Type = "ProfileBanner"
Info.Rarity = "Mythic"

Info.Image = "rbxassetid://99328189920994"
Info.Gradient = Colors.Gradients.FireGradient

--

return Info
