local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ButtonBase = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TournamentProcessor = require(Package.Components.Processors.Tournament)
}

type Properties = {
    TournamentId: Fusion.UsedAs<string>?,
    Selected: Fusion.UsedAs<boolean>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local button = scope:Value()
    local _intro = scope:Intro(12)
    local tournamentStates = scope:TournamentProcessor(props)
    local buttonStates = scope:ButtonStates(button)

    -- Styling
    local gradient = tournamentStates.Gradient

    return button:set(scope:ButtonBase({
        Size = props.Size or UDim2.new(1, 0, 0, 150),
        DisableScaling = true,
        Selected = props.Selected,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        DirectChildren = props.DirectChildren,

        [OnEvent("Activated")] = props[OnEvent("Activated")],

        Content = {

            scope:StyledBlock({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 8, 1, 12), buttonStates.Spring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.None,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 18),
                        PaddingRight = UDim.new(0, 18),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Map = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = tournamentStates.DisplayName,
                        TextSize = 20,
                        TextTransparency = 0.25,
                        TextWrapped = true,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        TextXAlignment = Enum.TextXAlignment.Left
                    }),
                    Type = scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = tournamentStates.TournamentName,
                        TextSize = 28,
                        TextGradient = gradient,
                        GradientRotation = 90,
                        LayoutOrder = 10
                    }),
                    PlayerCount = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local playerLimit = use(tournamentStates.PlayerLimit) or 1
                            local suffix = if playerLimit == 1 then "" else "s"
                            return `Max {playerLimit} Player{suffix}`
                        end),
                        TextSize = 20,
                        TextTransparency = 0.35,
                        TextWrapped = true,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 20
                    })
                },
                Styling = {
                    Fill = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0,
                        BackgroundColor3 = Colors.Black,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            MapPreview = scope:New "ImageLabel" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                Image = scope:Fallback(tournamentStates.PreviewImage, ""),
                                ImageTransparency = scope:Switch(buttonStates.Selected)({
                                    Default = scope:Lerp(0.75, 0.5, buttonStates.HoverSpring),
                                    [true] = scope:Lerp(0.5, 0.25, buttonStates.HoverSpring)
                                }),
                                ScaleType = Enum.ScaleType.Crop,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    },
                                    scope:New "UIGradient" {
                                        Transparency = NumberSequence.new(0, 1),
                                        Rotation = 90
                                    }
                                }
                            },
                            Selection = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.Selected) then
                                    return scope:Stroke({
                                        Thickness = 2,
                                        Inset = -2,
                                        Color = Colors.White,
                                        Transparency = 0.25,
                                        CornerRadius = props.CornerRadius
                                    })
                                end
                            end),
                            scope:HoverStroke({
                                Hovering = buttonStates.Hovering,
                                CornerRadius = props.CornerRadius
                            }),
                            InnerStroke = scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.DarkGray,
                                Transparency = scope:Switch(buttonStates.Selected)({
                                    Default = scope:Lerp(0.5, 0.25, buttonStates.HoverSpring),
                                    [true] = scope:Lerp(0.25, 0, buttonStates.HoverSpring)
                                }),
                                CornerRadius = props.CornerRadius,
                                ZIndex = 10,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = gradient,
                                        Rotation = 90
                                    }
                                }
                            }),
                            scope:Stroke({
                                Thickness = 3,
                                Color = Colors.Black,
                                CornerRadius = props.CornerRadius,
                                ZIndex = -10
                            }),
                            Footer = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Position = UDim2.fromScale(0, 1),
                                AnchorPoint = Vector2.yAxis,
                                ZIndex = 20,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 8),
                                        PaddingRight = UDim.new(0, 8),
                                        PaddingTop = UDim.new(0, 8),
                                        PaddingBottom = UDim.new(0, 8)
                                    },
                                    ResetTimer = scope:StyledBlock({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 6),

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 6),
                                                PaddingRight = UDim.new(0, 6),
                                                PaddingTop = UDim.new(0, 6),
                                                PaddingBottom = UDim.new(0, 6)
                                            },
                                            scope:Icon_26px({
                                                Icon = Images.Icons_26px.Clock,
                                                ImageTransparency = 0.25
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
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                LayoutOrder = 10,

                                                [Children] = scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                }
                                            })
                                        },
                                        Styling = {
                                            Fill = scope:New "Frame" {
                                                Size = UDim2.fromScale(1, 1),
                                                BackgroundColor3 = Colors.DarkerGray,

                                                [Children] = scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 6)
                                                }
                                            },
                                            scope:Stroke({
                                                Thickness = 2,
                                                Inset = 2,
                                                Color = Colors.DarkGray,
                                                Transparency = 0.5,
                                                CornerRadius = UDim.new(0, 6),
                                                ZIndex = 10
                                            })
                                        }
                                    })
                                }
                            })
                        }
                    }
                }
            })
        }
    }))
end
