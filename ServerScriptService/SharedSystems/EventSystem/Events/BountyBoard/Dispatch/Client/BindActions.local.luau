local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage:WaitForChild("State"))
local scoped = Fusion.scoped

local Components = {}
local scope = scoped(Fusion, State, Components)

scope:BindAction("BountyBoard_RerollQuest", function(questName: string, skipMythic: boolean)
    Nodes.BOUNTY_BOARD_REROLL_QUEST:FireServer(questName, skipMythic)
end)
