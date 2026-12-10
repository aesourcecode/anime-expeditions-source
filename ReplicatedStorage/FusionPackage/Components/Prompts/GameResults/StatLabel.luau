local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

type Properties = {
    Stat: Fusion.UsedAs<string>,
    Value: Fusion.UsedAs<number>,

    [any]: any
}

local CORNER_RADIUS = UDim.new(0, 6)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local _intro = scope:Intro(12)
    local icon = scope:Switch(props.Stat)({
        TotalTime = Images.Icons_26px.Clock,
        TotalYen = Images.Icons_26px.Yen,
        TotalKills = Images.Icons_26px.Skull,
        TotalDamage = Images.Icons_26px.Sword
    })
    local hasIcon = scope:IsValid(icon, "string")

    local statDisplayName = scope:Fallback(scope:KeyOf(Constants.StatDisplayNames, props.Stat), props.Stat)
    local formattedValue = scope:Computed(function(use, scope: typeof(scope))
        local value = use(props.Value) or 0
        local stat = use(props.Stat)

        if stat == "TotalTime" then
            return Utils.formatTime(value, 2, "Short")
        end
        return Utils.formatNumber(value)
    end)

    return scope:Block({
        Size = props.Size or UDim2.new(1, 0, 0, 24),
        AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.Y,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 0,
        BackgroundColor3 = Colors.DarkerGray,
        FillDirection = Enum.FillDirection.Vertical,
        VerticalAlignment = Enum.VerticalAlignment.Top,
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
                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8)
                    },
                    Icon = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasIcon) then
                            return scope:Icon_26px({
                                Icon = icon,
                                ImageTransparency = 0.25,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.None
                                }
                            })
                        end
                    end),
                    Stat = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = statDisplayName,
                        TextSize = 18,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        LayoutOrder = 10
                    }),
                    Value = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = formattedValue,
                        TextSize = 18,
                        TextGradient = Colors.Gradients.BrightBlue,
                        GradientRotation = -90,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 20
                    })
                }
            }),

            Styling = scope:Sizeless({
                ZIndex = -100,

                [Children] = {
                    scope:ShineSwipe({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0.75,
                        Lifetime = 1,
                        Rotation = 0,
                        CornerRadius = CORNER_RADIUS,
                        ZIndex = 4
                    }),
                    scope:Stroke({
                        Inset = 2,
                        Thickness = 2,
                        Transparency = 0.95,
                        Color = Colors.White,
                        CornerRadius = CORNER_RADIUS
                    })
                }
            })
        }
    })
end
