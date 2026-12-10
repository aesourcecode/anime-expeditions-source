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

    return scope:Frame({
        Size = UDim2.new(1, 64, 1, 0),
        ZIndex = 14,

        [Children] = {
            scope:Image({
                Size = UDim2.fromOffset(712, 530),
                Position = UDim2.new(0, -12, 0.4, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                Image = "rbxassetid://128326037499632",
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = 10,

                [Children] = scope:New "UIScale" {
                    Scale = 0.125
                }
            }),
            scope:Image({
                Size = UDim2.new(1 / 0.3, 0, 0, 197),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Image = "rbxassetid://105520536707445",
                ScaleType = Enum.ScaleType.Slice,
                SliceCenter = Rect.new(506, 120, 524, 142),

                [Children] = scope:New "UIScale" {
                    Scale = 0.3
                }
            }),

            Detailed = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Detailed) then
                    return {
                        scope:DirectionalSpecks({
                            Size = UDim2.fromScale(1, 1),
                            Gradient = titleStates.AssetGradient,
                            Count = 12,
                            Speed = 2,
                            Direction = Vector2.xAxis,
                            ZIndex = 25
                        })
                    }
                end
            end)
        }
    })
end
