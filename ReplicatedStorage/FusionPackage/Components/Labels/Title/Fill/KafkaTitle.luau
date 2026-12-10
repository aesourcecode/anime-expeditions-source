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
                Size = UDim2.fromScale(2, 74 / 150),
                Position = UDim2.new(0, 0, 0, 3),
                AnchorPoint = Vector2.yAxis,
                Image = "rbxassetid://90804882872230",
                ImageHeight = 148,
                ImageWidth = 574,
                ScaleType = Enum.ScaleType.Fit,

                [Children] = scope:New "UIAspectRatioConstraint" {
                    AspectRatio = 574 / 148
                }
            }),
            scope:Image({
                Size = UDim2.fromScale(2, 48 / 150),
                Position = UDim2.new(0, 0, 1, -3),
                Image = "rbxassetid://121317198485081",
                ImageHeight = 96,
                ImageWidth = 574,
                ScaleType = Enum.ScaleType.Fit,

                [Children] = scope:New "UIAspectRatioConstraint" {
                    AspectRatio = 574 / 96
                }
            })
        }
    }))
end
