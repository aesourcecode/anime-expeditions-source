local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    BannerProcessor = require(Package.Components.Processors.Banner)
}

type Properties = ButtonBase.Properties & {
    Banner: Fusion.UsedAs<string?>,
    Locked: Fusion.UsedAs<boolean>,

    Text: Fusion.UsedAs<string>?,
    SubText: Fusion.UsedAs<string>?,
    TextSize: number?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(180, 72),
    DisableScaling = true,
    SubText = "Banner",
    TextSize = 24,
    CornerRadius = UDim.new(0, 8),
    HoverSize = UDim2.new(1, 8, 1, 12),
    Interactable = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local bannerStates = scope:BannerProcessor(props)

    -- Styling
    local button = scope:Value()
    local shineParent = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local isDisabled = scope:Computed(function(use)
        return not use(props.Interactable) and not use(props.Selected)
    end)

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,
            Gradient = bannerStates.Gradient,
            Lifetime = 1,
            Rotation = -90,
            CornerRadius = props.CornerRadius,
            ZIndex = 5,
            Parent = shineParent
        })
    end
    scope:Observer(buttonStates.Pressing):onChange(function()
        if peek(buttonStates.Pressing) then
            shine()
        end
    end)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        LayoutOrder = bannerStates.LayoutOrder,

        Content = scope:StyledBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,

            Content = {
                props.Content,

                scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = props.Text or bannerStates.Name,
                    TextSize = props.TextSize,
                    TextColor3 = scope:Switch(isDisabled)({
                        Default = Colors.White,
                        [true] = Colors.Gray
                    }),
                    TextGradient = scope:ScrollingGradient({
                        ColorSequence = scope:Computed(function(use, scope: typeof(scope))
                            if use(props.Selected) then
                                return use(bannerStates.Gradient)
                            end
                            return Colors.Gradients.SolidWhite
                        end)
                    }),
                    GradientRotation = 0
                }),
                scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = props.SubText,
                    TextSize = props.TextSize * (16 / 24),
                    TextTransparency = 0.25,
                    TextColor3 = scope:Switch(isDisabled)({
                        Default = Colors.White,
                        [true] = Colors.Gray
                    }),
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                    LayoutOrder = 10
                })
            },
            Styling = {
                props.Styling,

                Background = shineParent:set(scope:New "ImageLabel" {
                    Size = scope:Lerp(UDim2.fromScale(1, 1), props.HoverSize, buttonStates.Spring),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 0,
                    BackgroundColor3 = Colors.Black,
                    Image = scope:Fallback(bannerStates.Background, ""),
                    ImageTransparency = scope:Switch(isDisabled)({
                        Default = scope:Lerp(0.75, 0.5, buttonStates.SelectionSpring),
                        [true] = scope:Lerp(0.85, 0.75, buttonStates.SelectionSpring)
                    }),
                    ScaleType = Enum.ScaleType.Crop,
                    ZIndex = -10,

                    [Children] = {
                        Overlay = scope:AssetIcon({
                            Size = UDim2.fromOffset(48, 48),
                            Position = UDim2.fromScale(0.5, 0),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Asset = bannerStates.Currency,
                            ZIndex = 100
                        }),
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        },
                        Selected = scope:Computed(function(use, scope: typeof(scope))
                            if use(buttonStates.Selected) then
                                return scope:Stroke({
                                    Thickness = 2,
                                    Inset = -2,
                                    Color = Colors.White,
                                    Transparency = 0.25,
                                    CornerRadius = props.CornerRadius
                                })
                            end
                        end),
                        Hovering = scope:HoverStroke({
                            Hovering = buttonStates.Hovering,
                            CornerRadius = props.CornerRadius
                        }),
                        Gradient = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = scope:Switch(isDisabled)({
                                Default = 0.5,
                                [true] = 0.75
                            }),
                            ZIndex = -9,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = props.CornerRadius
                                },
                                scope:New "UIGradient" {
                                    Transparency = NumberSequence.new(1, 0),
                                    Color = bannerStates.Gradient,
                                    Rotation = 90
                                }
                            }
                        },
                        OuterStroke = scope:Stroke({
                            Thickness = 4,
                            Inset = 2,
                            Transparency = 0,
                            CornerRadius = props.CornerRadius,
                            ZIndex = -10
                        }),
                        InnerStroke = scope:Stroke({
                            Thickness = 2,
                            Inset = 2,
                            Color = Colors.White,
                            Transparency = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.Selected) then
                                    return 0.25
                                end
                                if use(isDisabled) then
                                    return 0.75
                                end
                                return 0.5
                            end),
                            CornerRadius = props.CornerRadius,
                            ZIndex = -5,

                            [Children] = scope:New "UIGradient" {
                                Color = scope:ScrollingGradient({
                                    ColorSequence = bannerStates.Gradient
                                }),
                                Rotation = 45
                            }
                        })
                    }
                })
            }
        })
    })))
end
