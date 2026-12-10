local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local DefaultFill = require(Package.Components.Labels.Title.Fill.Default)
local TitleProcessor = require(Package.Components.Processors.Asset.Title)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    GradientShine = require(Package.Components.Effects.GradientShine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Sparkles = require(Package.Components.Effects.Sparkles),
    Sparkle = require(Package.Components.Effects.Flipbook.Sparkle),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TitleProcessor = require(Package.Components.Processors.Asset.Title),
    DefaultFill = require(Package.Components.Labels.Title.Fill.Default)
}
type Properties = DefaultFill.Properties
local DefaultProperties: Properties = {
    CornerRadius = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local titleStates: TitleProcessor.State = props.TitleStates or scope:TitleProcessor(props)
    local brightGradient = scope:Output(Utils.overlay, titleStates.AssetGradient)
    local ratio = 44 / 150

    return scope:DefaultFill(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:Image({
                Size = UDim2.new(1 / ratio, 10 + 61, 236 / 150 / ratio, 0),
                Position = UDim2.new(0, -12 * ratio, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                Image = "rbxassetid://81891523559290",
                ScaleType = Enum.ScaleType.Slice,
                SliceCenter = Rect.new(357, 236 / 2, 510, 236 / 2),
                ZIndex = 14,

                [Children] = scope:New "UIScale" {
                    Scale = ratio
                }
            }),
            scope:Image({
                Size = UDim2.new(1 / ratio, 10 + 61 - 4, 236 / 150 / ratio, -4),
                Position = UDim2.new(0, -12 * ratio, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                Image = "rbxassetid://81891523559290",
                ImageColor3 = Colors.Black,
                ScaleType = Enum.ScaleType.Slice,
                SliceCenter = Rect.new(357, 236 / 2, 510, 236 / 2),
                ZIndex = 13,

                [Children] = scope:New "UIScale" {
                    Scale = ratio
                }
            }),
            Detailed = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Detailed) then
                    return {
                        scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 0.75,
                            ZIndex = 15,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = props.CornerRadius
                                },
                                scope:GradientShine({
                                    Color = scope:ScrollingGradient({
                                        ColorSequence = brightGradient
                                    }),
                                    Speed = 0.5,
                                    Interval = 1,
                                    Rotation = 0
                                })
                            }
                        },
                        scope:DirectionalSpecks({
                            Size = UDim2.fromScale(1, 1),
                            Gradient = brightGradient,
                            Count = 12,
                            Speed = 2,
                            Direction = Vector2.xAxis,
                            ZIndex = 25
                        }),
                        scope:Sparkles({
                            Size = UDim2.new(1, -6, 1, -6),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Gradient = brightGradient,
                            Count = 8,
                            ZIndex = 25
                        })
                    }
                end
            end)
        }
    }))
end
