local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local _isServer = RunService:IsServer()

return function(registry)
    registry:RegisterType("rarity", registry.Cmdr.Util.MakeEnumType("rarity", Information.OrderedRarities))
end
