local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local TitleProcessor = require(Package.Components.Processors.Asset.Title)
local VerticalShineFill = require(Package.Components.Labels.Title.Fill.VerticalShine)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    GradientShine = require(Package.Components.Effects.GradientShine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Sparkles = require(Package.Components.Effects.Sparkles),
    Sparkle = require(Package.Components.Effects.Flipbook.Sparkle),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TitleProcessor = require(Package.Components.Processors.Asset.Title),
    VerticalShineFill = require(Package.Components.Labels.Title.Fill.VerticalShine)
}
type Properties = VerticalShineFill.Properties
local DefaultProperties: Properties = {
    CornerRadius = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local titleStates: TitleProcessor.State = props.TitleStates or scope:TitleProcessor(props)

    return scope:VerticalShineFill(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:Image({
                Size = UDim2.fromScale(2, 135 / 150),
                Position = UDim2.fromScale(0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.6),
                Image = "rbxassetid://132805265743314",
                ImageHeight = 135,
                ImageWidth = 508,
                ScaleType = Enum.ScaleType.Fit,

                [Children] = scope:New "UIAspectRatioConstraint" {
                    AspectRatio = 508 / 135
                }
            }),
            scope:Image({
                Size = UDim2.fromScale(2, 135 / 150),
                Position = UDim2.fromScale(0.5, 1),
                AnchorPoint = Vector2.new(0.5, 0.4),
                Image = "rbxassetid://132805265743314",
                ImageHeight = 135,
                ImageWidth = 508,
                MirrorYAxis = true,
                ScaleType = Enum.ScaleType.Fit,

                [Children] = scope:New "UIAspectRatioConstraint" {
                    AspectRatio = 508 / 135
                }
            }),
            scope:Image({
                Size = UDim2.fromScale(2, 230 / 150),
                Position = UDim2.fromScale(1, 0.5),
                AnchorPoint = Vector2.new(0.7, 0.5),
                Image = "rbxassetid://100371324277630",
                ImageHeight = 230,
                ImageWidth = 193,
                ScaleType = Enum.ScaleType.Fit,

                [Children] = scope:New "UIAspectRatioConstraint" {
                    AspectRatio = 193 / 230
                }
            })
        }
    }))
end
