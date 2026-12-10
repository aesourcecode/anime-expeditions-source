local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    SummonHealth = require(FusionPackage.Components.Game.SummonHealth)
}

local scope = scoped(Fusion, State, Components)
local isSettingEnabled = scope:KeyOf(Dependencies.PlayerData, "Settings", "DisplayHealthBars")

scope:ScreenGui({
    Name = "SummonHealth",
    ClipToDeviceSafeArea = false,
    DisplayOrder = -10,

    [Children] = {
        scope:Computed(function(use)
            if use(isSettingEnabled) ~= false then
                return scope:SummonHealth({})
            end
        end)
    }
})
