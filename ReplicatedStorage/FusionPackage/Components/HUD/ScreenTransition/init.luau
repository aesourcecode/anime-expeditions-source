local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Noise = require(Package.Components.Patterns.Noise),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    LogoVector = require(Package.Components.Decals.LogoVector),
    Divider = require(Package.Components.Decals.Divider),
    Shine = require(Package.Components.Effects.Shine)
}

export type Properties = {
    Style: Fusion.UsedAs<string>?,
    Enabled: Fusion.UsedAs<boolean>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    MapParameters: Fusion.UsedAs<{
        MapName: Fusion.UsedAs<string>?,
        ActName: Fusion.UsedAs<string>?,
        Difficulty: Fusion.UsedAs<string>?,
        Gamemode: Fusion.UsedAs<string>?
    }>?,
    DisplayOrder: Fusion.UsedAs<number>?,
    Parent: Fusion.Child,
    [any]: any
}
local DefaultProperties: Properties = {
    Style = "Default",
    DisplayOrder = 10000,
    Parent = if RunService:IsRunning() then Players.LocalPlayer:WaitForChild("PlayerGui") else CoreGui
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local styleConstructor = scope:Fallback(scope:ChildOf(script, props.Style), script.Default)

    -- Disable movement
    if RunService:IsRunning() then
        table.insert(scope, Actions.ToggleControls(false))
    end

    return scope:New "ScreenGui" {
        Name = "ScreenTransition",
        IgnoreGuiInset = true,
        DisplayOrder = props.DisplayOrder,
        ClipToDeviceSafeArea = false,
        ScreenInsets = Enum.ScreenInsets.None,
        Parent = props.Parent,

        [Children] = scope:Construct(styleConstructor, props)
    }
end
