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
    local _brightGradient = scope:Output(Utils.overlay, titleStates.AssetGradient)

    local osClock = scope:OsClock(1 / 25)
    local alpha = scope:Computed(function(use)
        local isDetailed = use(props.Detailed)
        if not isDetailed then
            return 0
        end

        local osClock = use(osClock) or 0
        return osClock / 128 % 1
    end)

    return scope:VerticalShineFill(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:Image({
                Size = UDim2.fromScale(2, 56 / 150),
                Position = UDim2.new(0, 0, 0, 3),
                AnchorPoint = Vector2.yAxis,
                Image = "rbxassetid://90965316410786",
                ImageHeight = 112,
                ImageWidth = 576,
                ScaleType = Enum.ScaleType.Fit,

                [Children] = scope:New "UIAspectRatioConstraint" {
                    AspectRatio = 576 / 112
                }
            }),
            scope:Image({
                Size = UDim2.fromScale(2, 56 / 150),
                Position = UDim2.new(0, 0, 1, -3),
                Image = "rbxassetid://90965316410786",
                ImageHeight = 112,
                ImageWidth = 576,
                MirrorYAxis = true,
                ScaleType = Enum.ScaleType.Fit,

                [Children] = scope:New "UIAspectRatioConstraint" {
                    AspectRatio = 576 / 112
                }
            }),
            scope:Image({
                Size = UDim2.fromScale(2, 320 / 150),
                Position = UDim2.fromScale(1, 0.5),
                AnchorPoint = Vector2.new(0.75, 0.5),
                Rotation = scope:Lerp(0, 360, alpha),
                Image = "rbxassetid://106081225613986",
                ImageHeight = 572,
                ImageWidth = 560,
                MirrorYAxis = true,
                ScaleType = Enum.ScaleType.Fit,

                [Children] = scope:New "UIAspectRatioConstraint" {
                    AspectRatio = 560 / 572
                }
            })
        }
    }))
end
