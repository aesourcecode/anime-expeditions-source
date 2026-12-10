local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    GameUnitBillboards = require(FusionPackage.Components.Game.GameUnitBillboards)
}

local scope = scoped(Fusion, State, Components)

scope:ScreenGui({
    Name = "GameUnitBillboards",
    ClipToDeviceSafeArea = false,
    DisplayOrder = -10,

    [Children] = {
        scope:GameUnitBillboards({})
    }
})
