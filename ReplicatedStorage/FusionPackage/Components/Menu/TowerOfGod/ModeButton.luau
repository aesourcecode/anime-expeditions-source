local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    NotificationIcon = require(Package.Components.Icons.Notification),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    ButtonBase = require(Package.Components.Base.Button),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    WheelDesign = require(Package.Components.Decals.WheelDesign),
    MapIsland = require(Package.Components.Decals.MapIsland),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MapProcessor = require(Package.Components.Processors.Map),
    TournamentProcessor = require(Package.Components.Processors.Tournament)
}

type Properties = ButtonBase.Properties & {
    Gamemode: Fusion.UsedAs<string>?,
    Mode: Fusion.UsedAs<string>?
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 160),
    AnchorPoint = Vector2.zero,
    DisableScaling = true,
    CornerRadius = UDim.new(0, 8),
    Gamemode = "TowerOfGod",

    -- HoverSound = "TowerHover",
    ClickSound = "TowerClick"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local tournamentStates = scope:TournamentProcessor({
        TournamentId = scope:Switch(props.Mode)({
            Default = "TowerOfGod",
            Traitless = "TowerOfGod_Traitless"
        })
    })
    local clearedFloor = tournamentStates.HighestScore
    local currentFloor = scope:Computed(function(use)
        local clearedFloor = use(clearedFloor) or 0
        return clearedFloor + 1
    end)
    local mapStates = scope:QueueDataProcessor({
        Gamemode = props.Gamemode,
        Floor = currentFloor,
        Mode = props.Mode
    })

    -- Styling
    local button = scope:Value()
    local backgroundEffect = scope:Value()
    local overlayEffect = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local gradient = mapStates.GamemodeGradient

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.25,
            Gradient = gradient,
            Lifetime = 1,
            Rotation = -90,
            ZIndex = 4,
            CornerRadius = props.CornerRadius,
            Parent = backgroundEffect
        })
        scope:DirectionalBurst({
            Size = UDim2.fromScale(1.5, 1),
            Gradient = gradient,
            Count = 6,
            Lifetime = 2,
            Direction = -Vector2.yAxis,
            Parent = overlayEffect
        })
    end

    scope:Observer(props.Selected):onBind(function()
        if peek(props.Selected) then
            shine()
        end
    end)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Content = {

            scope:StyledBlock({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 12, 1, 12), buttonStates.Spring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, -2),

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = mapStates.GamemodeDisplayName,
                        TextSize = 20,
                        TextGradient = gradient,
                        GradientRotation = 90,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Output(string.format, "Floor %i", currentFloor),
                        TextSize = 28,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 10
                    }),
                    Timer = {
                        scope:New "Frame" {
                            Size = UDim2.fromOffset(0, 16),
                            LayoutOrder = 15,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        },
                        scope:ThemedBlock({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 6),
                            Theme = "FutureGray",
                            LayoutOrder = 20,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 6),
                                    PaddingRight = UDim.new(0, 6),
                                    PaddingTop = UDim.new(0, 2),
                                    PaddingBottom = UDim.new(0, 2)
                                },
                                scope:Icon_26px({
                                    Icon = Images.Icons_26px.Clock,
                                    ImageTransparency = 0.25,
                                    LayoutOrder = 10
                                }),
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = scope:Switch(tournamentStates.DisplayTimeLeft)({
                                        Default = scope:Output(
                                            string.format,
                                            "Ends %s",
                                            tournamentStates.DisplayTimeLeft
                                        ),
                                        Ended = tournamentStates.DisplayTimeLeft
                                    }),
                                    TextSize = 20,
                                    TextTransparency = 0.25,
                                    TextWrapped = true,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    TextXAlignment = Enum.TextXAlignment.Right,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            }
                        })
                    }
                },
                Styling = {
                    Fill = backgroundEffect:set(scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        ZIndex = -25,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            }
                        }
                    }),
                    MapPreview = scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Image = scope:Fallback(mapStates.PreviewImage, ""),
                        ImageTransparency = scope:Lerp(
                            scope:Switch(props.Selected)({
                                Default = 0.8,
                                [true] = 0.5
                            }),
                            0.25,
                            buttonStates.HoverSpring
                        ),
                        ScaleType = Enum.ScaleType.Crop,
                        ZIndex = -24,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }
                    },
                    Decal = scope:WheelDesign({
                        Size = UDim2.fromScale(1, 1),
                        ImageColor3 = Colors.Black,
                        ImageTransparency = 0.5,
                        ZIndex = -23,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            }
                        }
                    }),
                    Gradient = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = scope:Lerp(0.75, 0.5, buttonStates.HoverSpring),
                        ZIndex = -20,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new(1, 0),
                                Offset = scope:Lerp(Vector2.zero, Vector2.new(-0.25, 0), buttonStates.HoverSpring),
                                Rotation = 90
                            },
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            }
                        }
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.Black,
                        CornerRadius = props.CornerRadius,
                        ZIndex = 10
                    }),
                    scope:HoverStroke({
                        Inset = 0,
                        Hovering = buttonStates.Hovering,
                        CornerRadius = props.CornerRadius,
                        ZIndex = 10
                    }),
                    Selected = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Selected) then
                            return scope:Stroke({
                                Color = Colors.White,
                                Thickness = 2,
                                Transparency = 0.25,
                                CornerRadius = props.CornerRadius,
                                ZIndex = -10,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = gradient
                                    }
                                }
                            })
                        end
                    end),
                    LeftShine = scope:New "Frame" {
                        Size = UDim2.new(0.5, 0, 0, 80),
                        Position = UDim2.fromScale(0, 1),
                        AnchorPoint = Vector2.new(0, 1),
                        BackgroundTransparency = scope:Lerp(0.5, 0.25, buttonStates.HoverSpring),
                        ZIndex = 25,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 1),
                                    NumberSequenceKeypoint.new(0.5, 1),
                                    NumberSequenceKeypoint.new(0.501, 0.8),
                                    NumberSequenceKeypoint.new(1, 1)
                                }),
                                Rotation = 98
                            }
                        }
                    },
                    RightShine = scope:New "Frame" {
                        Size = UDim2.new(0.5, 0, 0, 80),
                        Position = UDim2.fromScale(1, 1),
                        AnchorPoint = Vector2.new(1, 1),
                        BackgroundTransparency = scope:Lerp(0.5, 0.25, buttonStates.HoverSpring),
                        ZIndex = 25,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 1),
                                    NumberSequenceKeypoint.new(0.5, 1),
                                    NumberSequenceKeypoint.new(0.501, 0.8),
                                    NumberSequenceKeypoint.new(1, 1)
                                }),
                                Rotation = 82
                            }
                        }
                    },
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.new(0, -16, 0.5, 0),
                        AnchorPoint = Vector2.new(0, 0.5),
                        BackgroundTransparency = 1,
                        ZIndex = 50,

                        [Children] = {
                            scope:New "UIAspectRatioConstraint" {},
                            scope:MapIsland({
                                Size = scope:Switch(props.Selected)({
                                    Default = UDim2.fromScale(1, 1),
                                    [true] = UDim2.new(1, 24, 1, 24)
                                }),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                MapStates = mapStates,
                                ImageColor3 = Colors.Black,
                                ScaleType = Enum.ScaleType.Fit,

                                [Children] = scope:MapIsland({
                                    Size = UDim2.new(1, -6, 1, -6),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    MapStates = mapStates,
                                    ImageColor3 = scope:Switch(props.Selected)({
                                        Default = Colors.Gray,
                                        [true] = Colors.White
                                    }),
                                    ScaleType = Enum.ScaleType.Fit
                                })
                            })
                        }
                    }
                },
                Overlay = {
                    overlayEffect:set(scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1
                    })
                }
            })
        }
    })))
end
