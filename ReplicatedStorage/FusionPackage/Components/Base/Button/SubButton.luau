local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    ButtonBase = require(Package.Components.ButtonBase),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Text: Fusion.UsedAs<string?>,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    Selected: Fusion.UsedAs<boolean>,
    Outlined: Fusion.UsedAs<boolean>,
    [any]: any
}

local CORNER_RADIUS = UDim.new(0, 8)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:ButtonBase({
        Size = props.Size or UDim2.fromOffset(180, 44),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint or Vector2.zero,
        Selected = props.Selected,
        LayoutOrder = props.LayoutOrder,
        Active = props.Active,
        ZIndex = props.ZIndex,

        [OnEvent("Activated")] = props[OnEvent("Activated")],
        [Keys.Tooltip] = props[Keys.Tooltip],

        [Children] = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.Black,

                [Children] = {
                    props[Children],

                    Text = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Text = scope:Fallback(props.Text, ""),
                        TextSize = 20,
                        ZIndex = 10
                    }),
                    Selected = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Selected) then
                            local osClock = scope:OsClock(1 / 60)

                            return scope:New "Frame" {
                                Size = UDim2.new(1, -6, 1, -6),
                                Position = UDim2.fromOffset(3, 3),
                                BackgroundTransparency = 0.5,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = scope:Fallback(props.Gradient, Colors.Gradients.White),
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 1),
                                            NumberSequenceKeypoint.new(0.5, 0),
                                            NumberSequenceKeypoint.new(1, 1)
                                        }),
                                        Rotation = 90,
                                        Offset = scope:Computed(function(use, scope: typeof(scope))
                                            local osClock = use(osClock)
                                            return Vector2.new(0, -osClock / 1.5 % 1 * 2 - 1)
                                        end)
                                    },
                                    scope:New "UICorner" {
                                        CornerRadius = CORNER_RADIUS - UDim.new(0, 3)
                                    }
                                }
                            }
                        end
                    end),

                    Outlined = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Outlined) then
                            return scope:Stroke({
                                Thickness = 2,
                                Inset = -2,
                                Color = Colors.White,
                                Transparency = 0.25,
                                CornerRadius = CORNER_RADIUS
                            })
                        end
                    end),

                    Styling = {
                        scope:New "UICorner" {
                            CornerRadius = CORNER_RADIUS
                        },
                        InnerStroke = scope:Stroke({
                            Thickness = 3,
                            Inset = 3,
                            Color = props.Color or Colors.White,
                            CornerRadius = CORNER_RADIUS,
                            ZIndex = 10,

                            [Children] = {
                                scope:New "UIGradient" {
                                    Color = props.Gradient,
                                    Rotation = 90
                                }
                            }
                        }),
                        OuterStroke = scope:Stroke({
                            Thickness = 2,
                            Color = Colors.Black,
                            Transparency = 0.25,
                            CornerRadius = CORNER_RADIUS,
                            ZIndex = 10
                        }),
                        Gradient = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundColor3 = props.Color or Colors.White,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = CORNER_RADIUS
                                },
                                scope:New "UIGradient" {
                                    Transparency = NumberSequence.new(0, 0.5),
                                    Color = props.Gradient,
                                    Rotation = 90
                                }
                            }
                        }
                    }
                }
            }
        }
    })
end
