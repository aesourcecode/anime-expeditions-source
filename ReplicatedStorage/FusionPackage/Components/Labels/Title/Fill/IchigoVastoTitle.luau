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
    UIShadow = require(Package.Components.Base.UIShadow),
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
    local _brightGradient = scope:Output(Utils.overlay, titleStates.AssetGradient)

    return scope:VerticalShineFill(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:Frame({
                Size = UDim2.fromScale(1, 1),

                [Children] = {
                    scope:UIShadow({
                        Color = Color3.fromHex("#FF6D6C"),
                        BlurRadius = UDim.new(0, 8),
                        Spread = UDim2.fromOffset(4, 4)
                    })
                }
            }),
            scope:Image({
                Size = UDim2.fromScale(2, 38 / 150),
                Position = UDim2.fromScale(0, 0),
                AnchorPoint = Vector2.new(0, 0.75),
                Image = "rbxassetid://140027410922345",
                ImageHeight = 38,
                ImageWidth = 273,
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = 100,

                [Children] = scope:New "UIAspectRatioConstraint" {
                    AspectRatio = 273 / 38
                }
            }),
            scope:Image({
                Size = UDim2.fromScale(2, 38 / 150),
                Position = UDim2.fromScale(0, 1),
                AnchorPoint = Vector2.new(0, 0.25),
                Image = "rbxassetid://140027410922345",
                ImageHeight = 38,
                ImageWidth = 273,
                MirrorYAxis = true,
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = 100,

                [Children] = scope:New "UIAspectRatioConstraint" {
                    AspectRatio = 273 / 38
                }
            })
        }
    }))
end
