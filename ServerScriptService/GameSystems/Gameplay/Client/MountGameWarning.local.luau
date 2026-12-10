local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Utils = require(FusionPackage.Utils)
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    GameWarning = require(FusionPackage.Components.Game.GameWarning)
}

local scope = scoped(Fusion, State, Components)

local screenGui = scope:ScreenGui({
    Name = "GameWarning",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 16
})

Nodes.SEND_GAME_WARNING:Connect(function(newData)
    scope:GameWarning(Utils.merge(newData, {
        Parent = screenGui
    }))
end)
