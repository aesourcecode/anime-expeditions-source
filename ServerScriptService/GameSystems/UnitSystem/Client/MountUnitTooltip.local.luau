local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local scoped = Fusion.scoped

local Components = {
    GameUnitTooltips = require(FusionPackage.Components.Game.GameUnitTooltips)
}

local scope = scoped(Fusion, State, Components)

scope:GameUnitTooltips({})
