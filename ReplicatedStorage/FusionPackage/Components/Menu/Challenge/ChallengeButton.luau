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
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ButtonBase = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    MapIsland = require(Package.Components.Decals.MapIsland),
    CompassHeader = require(Package.Components.Decals.CompassHeader),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ChallengeProcessor = require(Package.Components.Processors.Map.Challenge),
    StageHeader = require(Package.Components.Menu.MapSelection.StageHeader)
}

type Properties = {
    Type: Fusion.UsedAs<string>,
    Index: Fusion.UsedAs<number>,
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
    local buttonStates = scope:ButtonStates(button, 25, 1)
    local challengeStates = scope:ChallengeProcessor({
        ChallengeType = props.Type,
        ChallengeIndex = props.Index
    })
    local hasDailyLimit = scope:IsValid(challengeStates.DailyLimit)

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = scope:Switch(challengeStates.Available)({
        Default = Colors.Gradients.Grey,
        [true] = challengeStates.Gradient
    })

    return button:set(scope:ButtonBase({
        Size = props.Size or UDim2.new(1, 0, 0, 200),
        DisableScaling = true,
        Selected = props.Selected,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [OnEvent("Activated")] = props[OnEvent("Activated")],

        Content = {
            scope:StyledBlock({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 0, 1, 12), buttonStates.Spring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 40),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 18)
                    },
                    MapIsland = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UIAspectRatioConstraint" {},

                            scope:MapIsland({
                                Size = UDim2.fromScale(1.5, 1.5),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                MapStates = challengeStates,
                                ImageColor3 = scope:Switch(challengeStates.Available)({
                                    [false] = Colors.Gray,
                                    [true] = Colors.White
                                }),
                                ZIndex = 10
                            }),
                            Outline = scope:MapIsland({
                                Size = UDim2.new(1.5, 6, 1.5, 6),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                MapStates = challengeStates,
                                ImageColor3 = Colors.Black
                            }),
                            Check = scope:Computed(function(use, scope: typeof(scope))
                                if not use(challengeStates.Available) then
                                    return scope:Image({
                                        Size = UDim2.fromOffset(64, 64),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Image = Images.LargeCheck,
                                        ImageTransparency = 0.5,
                                        ImageColor3 = Colors.LightGray,
                                        ZIndex = 10
                                    })
                                end
                            end),
                            DailyLimit = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasDailyLimit) then
                                    return scope:StyledIconLabel({
                                        Position = UDim2.fromScale(0.5, 1),
                                        AnchorPoint = Vector2.new(0.5, 1),
                                        Icon = Images.Icons_26px.Target,
                                        Label = "Daily Limit",
                                        Text = scope:Output(
                                            string.format,
                                            "%i / %i",
                                            challengeStates.DailyAttemptsLeft,
                                            challengeStates.DailyLimit
                                        ),
                                        Gradient = gradient,
                                        ZIndex = 20
                                    })
                                end
                            end)
                        }
                    },
                    Content = scope:Block({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UIPadding" {
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:StageHeader({
                                Header = challengeStates.GamemodeDisplayName,
                                Title = scope:Output(
                                    string.format,
                                    scope:Switch(challengeStates.Available)({
                                        Default = "%s",
                                        [false] = Utils.strikethrough("%s")
                                    }),
                                    challengeStates.Label
                                ),
                                Subtitle = challengeStates.DifficultyLabel,
                                Gradient = gradient,
                                SubtitleGradient = challengeStates.DifficultyGradient,
                                CompassSize = UDim2.fromOffset(56, 56),
                                TextScale = 18 / 20,
                                Padding = UDim.new(0, 16)
                            }),
                            Rewards = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                BackgroundTransparency = 1,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 72)
                                    },
                                    scope:BlackVirtualScroller({
                                        ItemHeight = 64,
                                        Disabled = scope:Not(challengeStates.Available),
                                        Rewards = challengeStates.Rewards,
                                        SlotSize = 72,
                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                        ScrollingFrameConstructor = Components.RewardScroller,
                                        LayoutOrder = 10
                                    })
                                }
                            }
                        }
                    })
                },
                Styling = {
                    Fill = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            }
                        }
                    },
                    MapPreview = scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Image = scope:Fallback(challengeStates.PreviewImage, ""),
                        ImageTransparency = scope:Lerp(0.8, 0.5, buttonStates.HoverSpring),
                        ScaleType = Enum.ScaleType.Crop,
                        ZIndex = 10,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(1, 0)
                            }
                        }
                    },
                    scope:HoverStroke({
                        Hovering = buttonStates.Hovering,
                        CornerRadius = props.CornerRadius
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.DarkGray,
                        Transparency = 0.5,
                        CornerRadius = props.CornerRadius,
                        ZIndex = 20
                    })
                },
                Overlay = {
                    Right = scope:RoundFrame({
                        Size = UDim2.new(0, 40, 1, 0),
                        Position = UDim2.fromScale(1, 0),
                        AnchorPoint = Vector2.xAxis,
                        BackgroundColor3 = Colors.DarkerGray,
                        CornerRadius = props.CornerRadius,
                        CornerPosition = Vector2.new(1, 0.5),

                        DirectChildren = scope:Icon_26px({
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Icon = Images.Icons_26px.RightArrow,
                            ImageTransparency = scope:Lerp(0.5, 0, buttonStates.HoverSpring)
                        })
                    })
                }
            })
        }
    }))
end
