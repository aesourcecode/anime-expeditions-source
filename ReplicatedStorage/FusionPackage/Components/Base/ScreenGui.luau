local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Fusion = require("@packages/Fusion")
local Children = Fusion.Children
local innerScope = Fusion.innerScope

type Properties = {
    Name: Fusion.UsedAs<string>?,
    Enabled: Fusion.UsedAs<boolean>?,
    SafeAreaCompatibility: Fusion.UsedAs<Enum.SafeAreaCompatibility>?,
    ScreenInsets: Fusion.UsedAs<Enum.ScreenInsets>?,
    DisplayOrder: Fusion.UsedAs<number>?,
    Parent: Fusion.UsedAs<Fusion.Child>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties): ScreenGui
    local scope = innerScope(scope, Fusion)

    local localPlayer = Players.LocalPlayer
    local parent = if RunService:IsRunning() then Players.LocalPlayer:WaitForChild("PlayerGui") else CoreGui

    return scope:New "ScreenGui" {
        Name = props.Name,
        Enabled = props.Enabled,
        ClipToDeviceSafeArea = props.ClipToDeviceSafeArea,
        SafeAreaCompatibility = props.SafeAreaCompatibility or Enum.SafeAreaCompatibility.FullscreenExtension,
        ScreenInsets = props.ScreenInsets or Enum.ScreenInsets.DeviceSafeInsets,
        DisplayOrder = props.DisplayOrder,
        Parent = props.Parent or parent,

        [Children] = props[Children]
    }
end
