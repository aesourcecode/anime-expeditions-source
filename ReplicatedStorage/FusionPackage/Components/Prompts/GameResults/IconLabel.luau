local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Flow = require(Package.Components.Effects.Flow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SoftGlow = require(Package.Components.Decals.SoftGlow)
}

type Properties = {
    Text: Fusion.UsedAs<string>,
    Icon: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

local CORNER_RADIUS = UDim.new(0, 6)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local hasIcon = scope:IsValid(props.Icon, "string")

    return scope:Block({
        Size = props.Size or UDim2.new(1, 0, 0, 24),
        AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.Y,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        FillDirection = Enum.FillDirection.Vertical,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            props[Children],

            scope:New "UICorner" {
                CornerRadius = CORNER_RADIUS
            },

            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 20),
                        PaddingRight = UDim.new(0, 20)
                    },
                    Icon = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasIcon) then
                            return scope:New "Frame" {
                                AutomaticSize = Enum.AutomaticSize.XY,
                                BackgroundTransparency = 1,
                                ZIndex = 100,

                                [Children] = {
                                    scope:Icon_26px({
                                        Icon = props.Icon,

                                        [Children] = scope:New "UIGradient" {
                                            Color = props.Gradient,
                                            Rotation = 45
                                        }
                                    }),
                                    scope:Sizeless({
                                        ZIndex = -100,

                                        [Children] = scope:SoftGlow({
                                            Size = UDim2.new(2, 0, 1, 32),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            ImageTransparency = 0.5,

                                            [Children] = {
                                                scope:New "UIGradient" {
                                                    Color = props.Gradient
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
                        TextSize = 24,
                        TextGradient = props.Gradient,
                        LayoutOrder = 10
                    })
                }
            }),

            Styling = scope:Sizeless({
                ZIndex = -100,

                [Children] = {
                    scope:Flow({
                        Size = UDim2.fromScale(0.5, 1),
                        Position = UDim2.fromScale(0, 0.5),
                        AnchorPoint = Vector2.new(0, 0.5),
                        Velocity = 0.3,
                        Length = 0.5,
                        Transparency = 0.5,
                        Gradient = props.Gradient
                    }),
                    scope:Flow({
                        Size = UDim2.fromScale(0.5, 1),
                        Position = UDim2.fromScale(0, 0.5),
                        AnchorPoint = Vector2.new(0, 0.5),
                        Velocity = 0.7,
                        Length = 1,
                        Transparency = 0.85,
                        Gradient = props.Gradient
                    })
                }
            })
        }
    })
end
