local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ButtonBase = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Noise = require(Package.Components.Patterns.Noise),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    StarDecal = require(Package.Components.Decals.StarDecal),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    RewardProcessor = require(Package.Components.Processors.Reward)
}

type Properties = ButtonBase.Properties & {
    Title: Fusion.UsedAs<string>?,
    Subtitle: Fusion.UsedAs<string>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    TitleGradient: Fusion.UsedAs<ColorSequence>?,
    Reward: Fusion.UsedAs<Types.RewardEntry>,
    Locked: Fusion.UsedAs<boolean>?,
    LockedText: Fusion.UsedAs<string>?
}
local DefaultProperties: Properties = {
    DisableScaling = true,
    CornerRadius = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local rewardStates = scope:RewardProcessor(props.Reward)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local gradient = props.Gradient
    local brightGradient = scope:Output(Utils.overlay, gradient)
    local buttonStyling = scope:Value()

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.25,
            Gradient = brightGradient,
            Lifetime = 1,
            Rotation = -90,
            ZIndex = 4,
            CornerRadius = props.CornerRadius,
            Parent = buttonStyling
        })
    end
    scope:Observer(buttonStates.Pressing):onChange(function()
        if peek(buttonStates.Pressing) then
            shine()
        end
    end)
    scope:Observer(buttonStates.Hovering):onChange(function()
        if peek(buttonStates.Hovering) then
            shine()
        end
    end)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Content = scope:StyledBlock({
            Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 12, 1, 12), buttonStates.Spring),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            AutomaticSize = Enum.AutomaticSize.None,
            VerticalAlignment = Enum.VerticalAlignment.Bottom,

            Content = {
                Header = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, -2),
                    ZIndex = 10,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12)
                        },
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = props.Title,
                            TextGradient = props.TitleGradient,
                            TextSize = 36,
                            StrokeTransparency = 0.2,
                            TextWrapped = true
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = props.Subtitle,
                            TextSize = 20,
                            TextColor3 = Colors.Black,
                            TextTransparency = 0.5,
                            StrokeTransparency = 1,
                            TextWrapped = true,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Heavy)
                        })
                    },
                    Styling = {
                        scope:RoundFrame({
                            BackgroundTransparency = 0.75,
                            CornerRadius = props.CornerRadius,
                            CornerPosition = Vector2.new(0.5, 0),

                            [Children] = {
                                scope:Noise({
                                    ImageTransparency = 0.9,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    }
                                })
                            }
                        }),
                        scope:New "Frame" {
                            Size = UDim2.new(1, 0, 0, 3),
                            Position = UDim2.fromScale(0, 1),
                            BackgroundTransparency = 0.75,
                            BackgroundColor3 = Colors.Black
                        }
                    }
                }),
                Content = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    ClipsDescendants = true,
                    LayoutOrder = 10,

                    Content = {
                        scope:AssetIcon({
                            Size = scope:Lerp(
                                UDim2.fromScale(0.7, 0.7),
                                UDim2.fromScale(0.75, 0.75),
                                buttonStates.Spring
                            ),
                            CameraOffset = Vector3.new(0, 0.5, 0),
                            CameraDistance = 9,
                            AssetStates = rewardStates,
                            HasTooltip = true
                        })
                    },
                    Styling = {
                        scope:SoftGlow({
                            Size = UDim2.fromScale(2, 2),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            ImageColor3 = Colors.Black,
                            ImageTransparency = 0.5
                        }),
                        scope:SparkleDecal({
                            Position = UDim2.fromScale(0, 0.025),
                            MirrorXAxis = true,
                            MirrorYAxis = true,

                            [Children] = scope:New "UIGradient" {
                                Transparency = NumberSequence.new(0, 1),
                                Rotation = 90
                            }
                        }),
                        scope:SparkleDecal({
                            Position = UDim2.fromScale(1, 0.975),
                            AnchorPoint = Vector2.one,

                            [Children] = scope:New "UIGradient" {
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        })
                    },

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }),
                Footer = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, -2),
                    LayoutOrder = 30,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 8),
                            PaddingBottom = UDim.new(0, 8),
                            PaddingLeft = UDim.new(0, 8),
                            PaddingRight = UDim.new(0, 8)
                        },
                        scope:PrimaryButton({
                            Size = UDim2.new(1, 0, 0, 56),
                            Icon = scope:Switch(props.Locked)({
                                Default = Images.Icons_26px.Gift,
                                [true] = Images.Icons_26px.Locked
                            }),

                            Text = scope:Switch(props.Claimed)({
                                Default = scope:Switch(props.Locked)({
                                    Default = "Claim Reward",
                                    [true] = scope:Fallback(props.LockedText, "Locked")
                                }),

                                [true] = "Claimed"
                            }),

                            TextSize = 24,
                            Gradient = Colors.Gradients.Green,
                            Disabled = scope:Or(props.Locked, props.Claimed),

                            [OnEvent("Activated")] = props[OnEvent("Activated")]
                        })
                    },
                    Styling = {
                        scope:RoundFrame({
                            BackgroundTransparency = 0.1,
                            BackgroundColor3 = Colors.Black,
                            CornerRadius = props.CornerRadius,
                            CornerPosition = Vector2.new(0.5, 1),

                            [Children] = {
                                scope:Noise({
                                    ImageTransparency = 0.9,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    }
                                })
                            }
                        }),
                        scope:New "Frame" {
                            Size = UDim2.new(1, 0, 0, 3),
                            AnchorPoint = Vector2.yAxis,
                            BackgroundTransparency = 0.75,
                            BackgroundColor3 = Colors.Black
                        }
                    }
                })
            },
            Styling = buttonStyling:set(scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Color = scope:Output(Utils.overlay, gradient, Colors.Black, 1),
                        Rotation = 90
                    },
                    scope:StarDecal({
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromScale(0, 1),
                        AnchorPoint = Vector2.yAxis,
                        ImageTransparency = 0.9,

                        [Children] = {
                            scope:New "UIAspectRatioConstraint" {},
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }
                    }),
                    scope:Noise({
                        ImageTransparency = 0.85,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }),
                    scope:ShineDecal({
                        Size = UDim2.fromScale(1, 1),
                        ImageTransparency = 0.85,

                        [Children] = {
                            scope:New "UIAspectRatioConstraint" {},
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            }
                        }
                    })
                }
            }),
            Overlay = {
                scope:Stroke({
                    Thickness = 2,
                    Inset = 2,
                    Color = Colors.Black,
                    Transparency = 0.5,
                    CornerRadius = props.CornerRadius
                }),
                scope:Stroke({
                    Thickness = 3,
                    Inset = 5,
                    Color = Colors.White,
                    Transparency = 0.9,
                    CornerRadius = props.CornerRadius
                }),
                scope:Stroke({
                    Thickness = 3,
                    Transparency = 0.5,
                    CornerRadius = props.CornerRadius
                }),
                scope:HoverStroke({
                    Hovering = buttonStates.Hovering,
                    CornerRadius = props.CornerRadius
                })
            }
        })
    })))
end
