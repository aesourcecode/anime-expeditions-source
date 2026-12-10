local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ConstructorModule = require(Shared:WaitForChild("HighlightConstructorModule"))

ConstructorModule.Listener()
