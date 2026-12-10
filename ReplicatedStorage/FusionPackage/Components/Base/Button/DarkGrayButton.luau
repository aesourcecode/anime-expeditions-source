local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ButtonBase = require(Package.Components.Base.Button),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    WheelDesign = require(Package.Components.Decals.StarDecal),
    Checkered = require(Package.Components.Patterns.Checkered),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing)
}

export type Properties = {
    Text: Fusion.UsedAs<string>,
    TextSize: Fusion.UsedAs<number>?,
    Icon: Fusion.UsedAs<string>,
    IconSize: Fusion.UsedAs<UDim2>?,
    Disabled: Fusion.UsedAs<boolean>?,
    Selected: Fusion.UsedAs<boolean>?,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    InactiveGradient: Fusion.UsedAs<ColorSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,
    Shiny: Fusion.UsedAs<boolean>?,
    FontFace: Fusion.UsedAs<Font>?,
    ScrollingGradient: boolean?,
    MirrorXAxis: boolean?,
    MirrorYAxis: boolean?,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 40),
    AnchorPoint = Vector2.zero,
    DisableScaling = true,
    TextSize = 20,
    CornerRadius = UDim.new(0, 6),
    InactiveGradient = ColorSequence.new(Colors.LightGray)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Styling
    local button = scope:Value()
    local effectParent = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local hasIcon = scope:IsValid(props.Icon)
    local hasText = scope:Computed(function(use)
        local text = use(props.Text) or ""
        return text ~= ""
    end)

    local gradient =
        scope:Fallback(props.Gradient, scope:Output(ColorSequence.new, props.Color), props.InactiveGradient)
    local buttonGradient = scope:Computed(function(use)
        local inactiveGradient: ColorSequence = use(props.InactiveGradient) or DefaultProperties.InactiveGradient

        if use(props.Disabled) then
            local keypoints = {}
            for index, keypoint in inactiveGradient.Keypoints do
                keypoints[index] = ColorSequenceKeypoint.new(keypoint.Time, keypoint.Value:Lerp(Colors.Black, 0.5))
            end
            return ColorSequence.new(keypoints)
        end
        if use(props.Selected) or use(buttonStates.Hovering) then
            return use(gradient)
        end
        return inactiveGradient
    end)
    if props.ScrollingGradient then
        buttonGradient = scope:ScrollingGradient({
            ColorSequence = buttonGradient,
            Keypoints = 3
        })
    end

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,
            Gradient = buttonGradient,
            Lifetime = 1,
            Rotation = -90,
            ZIndex = 5,
            CornerRadius = props.CornerRadius,
            Parent = effectParent
        })
    end
    table.insert(
        scope,
        scope:Observer(buttonStates.Pressing):onChange(function()
            if peek(buttonStates.Pressing) then
                shine()
            end
        end)
    )

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Interactable = scope:Not(props.Disabled),
        Selected = false,

        Content = scope:StyledBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),

            Content = {
                props.Content,
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12)
                },
                Icon = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasIcon) then
                        local iconTransparency = scope:Switch(props.Disabled)({
                            Default = 0,
                            [true] = 0.5
                        })

                        return scope:Icon_26px({
                            Icon = props.Icon,
                            Size = props.IconSize,
                            MirrorXAxis = props.IconMirrorXAxis,
                            MirrorYAxis = props.IconMirrorXAxis,
                            ImageTransparency = scope:Lerp(iconTransparency, 0, buttonStates.Spring),

                            [Children] = {
                                scope:New "UIGradient" {
                                    Color = scope:Output(Utils.overlay, buttonGradient),
                                    Rotation = 90
                                }
                            }
                        })
                    end
                end),
                Text = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasText) then
                        return scope:StyledTextLabel({
                            AutomaticSize = scope:Switch(hasIcon)({
                                [false] = Enum.AutomaticSize.Y,
                                [true] = Enum.AutomaticSize.XY
                            }),
                            Text = props.Text,
                            TextSize = props.TextSize,
                            TextTransparency = props.TextTransparency,
                            FontFace = props.FontFace or Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                            LayoutOrder = 10,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = scope:Switch(hasIcon)({
                                    [false] = Enum.UIFlexMode.Fill,
                                    [true] = Enum.UIFlexMode.None
                                })
                            }
                        })
                    end
                end)
            },
            Styling = effectParent:set(scope:New "Frame" {
                Size = scope:Lerp(UDim2.new(1, -48, 1, -48), UDim2.fromScale(1, 1), buttonStates.UIScale),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.Black,
                Transparency = 0.25,

                [Children] = {
                    props.Styling,

                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = scope:Lerp(0.5, 0, buttonStates.HoverSelectionSpring),

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = buttonGradient,
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }
                    },
                    scope:HoverStroke({
                        Gradient = buttonGradient,
                        Hovering = buttonStates.Hovering,
                        CornerRadius = props.CornerRadius
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.White,
                        Transparency = scope:Lerp(0.5, 0.5, buttonStates.HoverSelectionSpring),
                        CornerRadius = props.CornerRadius,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = buttonGradient,
                                Rotation = 90
                            }
                        }
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        Transparency = 0.25,
                        CornerRadius = props.CornerRadius
                    }),
                    Shiny = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Shiny) then
                            return scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 0.25,
                                ZIndex = 4,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = UDim.new(0.12, 0)
                                    },
                                    scope:GradientShine({
                                        Color = buttonGradient,
                                        Speed = 0.5,
                                        Interval = 0.5,
                                        Rotation = -90
                                    })
                                }
                            }
                        end
                    end)
                }
            }),
            Overlay = props.Overlay
        })
    })))
end
