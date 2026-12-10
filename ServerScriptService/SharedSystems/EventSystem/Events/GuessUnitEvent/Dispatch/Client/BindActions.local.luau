local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage:WaitForChild("State"))
local scoped = Fusion.scoped

local Components = {}
local _scope = scoped(Fusion, State, Components)

Nodes.SHENRON_EVENT_PROMPT_WISH_SELECTION:Connect(function() end)
