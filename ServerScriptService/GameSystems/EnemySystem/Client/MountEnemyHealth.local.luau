local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    EnemyHealth = require(FusionPackage.Components.Game.EnemyHealth)
}

local scope = scoped(Fusion, State, Components)
local isSettingEnabled = scope:KeyOf(Dependencies.PlayerData, "Settings", "DisplayHealthBars")

scope:ScreenGui({
    Name = "EnemyHealth",
    ClipToDeviceSafeArea = false,
    DisplayOrder = -11,

    [Children] = {
        scope:Computed(function(use, scope: typeof(scope))
            if use(isSettingEnabled) ~= false then
                return scope:EnemyHealth({})
            end
        end)
    }
})
