local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Flow = require(Package.Components.Effects.Flow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SoftGlow = require(Package.Components.Decals.SoftGlow)
}

type Properties = StyledBlock.Properties & StyledTextLabel.Properties & {
    Icon: Fusion.UsedAs<string>?
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 24),
    AutomaticSize = Enum.AutomaticSize.Y,
    CornerRadius = UDim.new(0, 6),

    GradientRotation = 0,
    TextTransparency = 0,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local hasIcon = scope:IsValid(props.Icon, "string")
    local gradient = scope:Fallback(props.TextGradient, Colors.Gradients.White)

    local flowPosition = scope:Switch(props.HorizontalAlignment)({
        Default = UDim2.fromScale(0, 0.5),
        [Enum.HorizontalAlignment.Right] = UDim2.fromScale(1, 0.5),
        [Enum.HorizontalAlignment.Center] = UDim2.fromScale(0.5, 0.5)
    })
    local flowAnchorPoint = scope:Switch(props.HorizontalAlignment)({
        Default = Vector2.new(0, 0.5),
        [Enum.HorizontalAlignment.Right] = Vector2.new(1, 0.5),
        [Enum.HorizontalAlignment.Center] = Vector2.new(0.5, 0.5)
    })

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            Icon = scope:Computed(function(use, scope: typeof(scope))
                if use(hasIcon) then
                    return scope:New "Frame" {
                        AutomaticSize = Enum.AutomaticSize.XY,
                        BackgroundTransparency = 1,
                        ZIndex = 100,

                        [Children] = {
                            scope:Icon_26px({
                                Icon = props.Icon,
                                ImageTransparency = props.TextTransparency,

                                [Children] = scope:New "UIGradient" {
                                    Color = gradient,
                                    Rotation = 45
                                }
                            }),
                            scope:Sizeless({
                                ZIndex = -100,

                                [Children] = scope:SoftGlow({
                                    Size = UDim2.new(2, 0, 1, 32),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    ImageTransparency = scope:Lerp(0.5, 1, props.TextTransparency),

                                    [Children] = {
                                        scope:New "UIGradient" {
                                            Color = gradient
                                        }
                                    }
                                })
                            })
                        }
                    }
                end
            end),
            Label = scope:GlowTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = props.Text,
                TextSize = props.TextSize or 24,
                TextColor3 = props.TextColor3,
                TextGradient = gradient,
                TextTransparency = props.TextTransparency,
                GradientRotation = props.GradientRotation,
                StrokeColor = props.StrokeColor,
                StrokeThickness = props.StrokeThickness,
                StrokeTransparency = props.StrokeTransparency,
                StrokeGradient = props.StrokeGradient,
                StrokeGradientRotation = props.StrokeGradientRotation,
                FontFace = props.FontFace,
                LineJoinMode = props.LineJoinMode,
                LayoutOrder = 10
            })
        },
        Styling = {
            props.Styling,

            scope:Flow({
                Size = scope:Switch(props.AutomaticSize)({
                    [Enum.AutomaticSize.Y] = UDim2.fromScale(0.5, 1),
                    Default = UDim2.fromScale(1.25, 1)
                }),
                Position = flowPosition,
                AnchorPoint = flowAnchorPoint,
                Transparency = scope:Lerp(0.5, 1, props.TextTransparency),
                Velocity = scope:Switch(props.HorizontalAlignment)({
                    Default = 0.3,
                    [Enum.HorizontalAlignment.Right] = -0.3
                }),
                Length = 0.5,
                Gradient = gradient
            }),
            scope:Flow({
                Size = scope:Switch(props.AutomaticSize)({
                    [Enum.AutomaticSize.Y] = UDim2.fromScale(0.5, 1),
                    Default = UDim2.fromScale(1.25, 1)
                }),
                Position = flowPosition,
                AnchorPoint = flowAnchorPoint,
                Velocity = scope:Switch(props.HorizontalAlignment)({
                    Default = 0.7,
                    [Enum.HorizontalAlignment.Right] = -0.7
                }),
                Length = 1,
                Transparency = scope:Lerp(0.85, 1, props.TextTransparency),
                Gradient = gradient
            })
        }
    }))
end
