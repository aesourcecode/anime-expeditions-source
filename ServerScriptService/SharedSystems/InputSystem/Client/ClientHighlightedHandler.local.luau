local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local HighlightGroup = require(Shared:WaitForChild("HighlightGroup"))

local highlight = HighlightGroup.new("Highlighted", {
    FillColor = Colors.White,
    FillTransparency = 1,
    OutlineColor = Colors.White,
    OutlineTransparency = 0
})

for _, tagged in CollectionService:GetTagged("Highlighted") do
    highlight:AddInstance(tagged)
end

CollectionService:GetInstanceAddedSignal("Highlighted"):Connect(function(tagged)
    highlight:AddInstance(tagged)
end)
CollectionService:GetInstanceRemovedSignal("Highlighted"):Connect(function(tagged)
    highlight:RemoveInstance(tagged)
end)
