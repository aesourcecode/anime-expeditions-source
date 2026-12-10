local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))

local Info = {}

Info.DisplayName = "Yellow Unit Indicator Color"
Info.Description = "Used to change your unit indicator colors!"

Info.Gradient = Colors.Gradients.BrightYellow

Info.Type = "Item"
Info.SubType = "AOEColor"
Info.Rarity = "Mythic"
Info.Icon = "rbxassetid://114328894217766"

--

return Info
