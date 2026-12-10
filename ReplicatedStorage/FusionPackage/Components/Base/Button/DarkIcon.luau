local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ButtonBase = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

export type Properties = ButtonBase.Properties & {
    Text: Fusion.UsedAs<string>,
    TextSize: Fusion.UsedAs<number>?,
    Icon: Fusion.UsedAs<string>,
    Enabled: Fusion.UsedAs<boolean>,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    GradientRotation: Fusion.UsedAs<number>?
}
local DefaultProperties = {
    Size = UDim2.fromOffset(40, 40),
    AnchorPoint = Vector2.zero,
    BackgroundColor3 = Colors.Black,
    CornerRadius = UDim.new(0, 6),
    DisableScaling = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local hasIcon = scope:IsValid(props.Icon)
    local hasText = scope:IsValid(props.Text)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Content = {
            scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    Icon = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasIcon) then
                            local iconTransparency = scope:Switch(props.Enabled)({
                                Default = 0.5,
                                [true] = 0
                            })
                            return scope:Icon_26px({
                                Icon = props.Icon,
                                MirrorXAxis = props.IconMirrorXAxis,
                                MirrorYAxis = props.IconMirrorXAxis,
                                ImageTransparency = scope:Lerp(iconTransparency, 0, buttonStates.Spring),
                                ZIndex = 50,

                                [Children] = scope:New "UIGradient" {
                                    Color = props.Gradient,
                                    Rotation = props.GradientRotation
                                }
                            })
                        end
                    end),
                    Text = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasText) then
                            local textTransparency = scope:Switch(props.Enabled)({
                                Default = 0.35,
                                [true] = 0
                            })
                            return scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = props.Text,
                                TextSize = props.TextSize,
                                TextTransparency = scope:Lerp(textTransparency, 0, buttonStates.Spring),
                                StrokeTransparency = scope:Lerp(textTransparency, 0, buttonStates.Spring),
                                FontFace = props.FontFace or Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                LayoutOrder = 10,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        end
                    end)
                },
                Styling = scope:New "Frame" {
                    Size = scope:Lerp(UDim2.new(1, -32, 1, -32), UDim2.fromScale(1, 1), buttonStates.UIScale),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = props.BackgroundColor3,
                    BackgroundTransparency = scope:Lerp(0.5, 0.25, buttonStates.Spring),

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        },
                        scope:Stroke({
                            Thickness = 2,
                            Inset = 2,
                            Color = props.BackgroundColor3,
                            Transparency = 0.25,
                            CornerRadius = props.CornerRadius,

                            [Children] = scope:New "UIGradient" {
                                Color = scope:ScrollingGradient({
                                    ColorSequence = props.Gradient
                                }),
                                Rotation = 45
                            }
                        }),
                        scope:HoverStroke({
                            Thickness = 2,
                            Inset = 0,
                            Hovering = buttonStates.Hovering,
                            CornerRadius = props.CornerRadius
                        })
                    }
                }
            })
        }
    })))
end
