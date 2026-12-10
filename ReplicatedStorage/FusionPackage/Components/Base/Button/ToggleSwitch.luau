local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock)
}

type Properties = ButtonBase.Properties & {
    Value: Fusion.UsedAs<boolean>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    Orientation: ("Horizontal" | "Vertical")?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(80, 40),
    TextSize = 22,
    Value = false,
    DisableScaling = true,
    CornerRadius = UDim.new(1, 0),
    Orientation = "Horizontal"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    local orientation = props.Orientation
    local color = scope:Switch(props.Value)({
        Default = Colors.Red,
        [true] = Colors.Green
    })
    local darkColor = scope:Output(Utils.overlay, color, Colors.Black, 0.5)
    local gradient = scope:Output(ColorSequence.new, color, darkColor)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Size = scope:Computed(function(use, scope: typeof(scope))
            local size = use(props.Size) or DefaultProperties.Size
            if props.Orientation == "Horizontal" then
                return size
            end
            return UDim2.new(size.Y, size.X)
        end),

        Content = scope:StyledBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),

            Content = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 6),
                    PaddingRight = UDim.new(0, 6),
                    PaddingTop = UDim.new(0, 6),
                    PaddingBottom = UDim.new(0, 6)
                },
                scope:Frame({
                    Size = UDim2.fromScale(1, 1),

                    [Children] = {
                        scope:Frame({
                            Size = scope:Switch(orientation)({
                                Horizontal = UDim2.new(0, 32, 1, 0),
                                Vertical = UDim2.new(1, 0, 0, 32)
                            }),
                            Position = scope:Spring(
                                scope:Switch(orientation)({
                                    Horizontal = scope:Switch(props.Value)({
                                        Default = UDim2.new(),
                                        [true] = UDim2.fromScale(1, 0)
                                    }),
                                    Vertical = scope:Switch(props.Value)({
                                        Default = UDim2.new(),
                                        [true] = UDim2.fromScale(0, 1)
                                    })
                                }),
                                25
                            ),
                            AnchorPoint = scope:Spring(
                                scope:Switch(orientation)({
                                    Horizontal = scope:Switch(props.Value)({
                                        Default = Vector2.zero,
                                        [true] = Vector2.xAxis
                                    }),
                                    Vertical = scope:Switch(props.Value)({
                                        Default = Vector2.zero,
                                        [true] = Vector2.yAxis
                                    })
                                }),
                                25
                            ),

                            [Children] = {
                                scope:Frame({
                                    Size = scope:Lerp(
                                        UDim2.fromScale(1, 1),
                                        UDim2.new(1, 8, 1, 8),
                                        buttonStates.Spring
                                    ),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    BackgroundTransparency = 0,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = props.CornerRadius
                                        },
                                        scope:New "UIGradient" {
                                            Color = gradient,
                                            Rotation = 90
                                        },
                                        scope:Frame({
                                            Size = UDim2.new(1, -6, 1, -6),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            BackgroundTransparency = 0.75,
                                            BackgroundColor3 = Colors.Black,
                                            ZIndex = 10,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = props.CornerRadius
                                                },
                                                scope:New "UIGradient" {
                                                    Transparency = NumberSequence.new(0.75, 0),
                                                    Rotation = 90
                                                }
                                            }
                                        })
                                    }
                                })
                            }
                        })
                    }
                })
            },
            Styling = scope:Frame({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 6, 1, 6), buttonStates.Spring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:HoverStroke({
                        Inset = 0,
                        Hovering = buttonStates.Hovering,
                        CornerRadius = props.CornerRadius
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.Black,
                        CornerRadius = props.CornerRadius
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 4,
                        Color = Colors.DarkGray,
                        Transparency = 0.5,
                        CornerRadius = props.CornerRadius
                    })
                }
            })
        })
    })))
end
--[[
Icon = scope:Switch(props.Value) { Default = props.DisabledIcon, [true] =
props.EnabledIcon, }, Text = scope:Switch(props.ShowText) { [true] =
scope:Switch(props.Value) { Default = props.DisabledText, [true] = props.EnabledText, },
}, Gradient = scope:Switch(props.Value) { Default = Colors.Gradients.Red, [true] =
Colors.Gradients.Green, },
]]
