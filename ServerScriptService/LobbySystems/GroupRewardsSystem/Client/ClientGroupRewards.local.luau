local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local scoped = Fusion.scoped

local scope = scoped(Fusion, State)

scope:BindAction("ClaimGroupRewards", function()
    Nodes.GROUP_REWARDS_CLAIM:FireServer()
end)
