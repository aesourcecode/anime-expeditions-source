local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    ButtonBase = require(Package.Components.Base.Button),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Shine = require(Package.Components.Effects.Shine),
    Burst = require(Package.Components.Effects.Burst),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    RewardCalendarProcessor = require(Package.Components.Processors.RewardCalendar),
    RewardProcessor = require(Package.Components.Processors.Reward),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo)
}

type Properties = {
    Day: Fusion.UsedAs<number>,
    Rewards: Fusion.UsedAs<{ Types.RewardEntry }>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    Locked: Fusion.UsedAs<boolean>,
    Claimed: Fusion.UsedAs<boolean>,
    [any]: any
}
local Parameters = {
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local intro = scope:Intro(12)
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local claimSpring = scope:Spring(scope:Value(0), 12, 0.5)
    local effectTime = scope:Value()
    local effectParent = scope:Value()

    local primaryRewardEntry = scope:KeyOf(props.Rewards, 1)
    local _primaryRewardStates = scope:RewardProcessor(primaryRewardEntry)

    local state = scope:Computed(function(use, scope: typeof(scope))
        if use(props.Locked) then
            return "Locked"
        end
        if use(props.Claimed) then
            return "Claimed"
        end
        return "Claimable"
    end)
    local gradient = scope:Switch(state)({
        Claimed = ColorSequence.new(Colors.DarkGray),
        Locked = ColorSequence.new(Colors.LightGray),
        Default = props.Gradient
    })

    local function shine(transparency: number?)
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = transparency or 0.75,
            Gradient = gradient,
            Lifetime = 1,
            Rotation = 45,
            CornerRadius = Parameters.CornerRadius,
            ZIndex = 10,
            Parent = effectParent
        })
    end
    shine()

    local function burst()
        scope:Burst({
            Size = UDim2.fromScale(2.5, 2.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Gradient = props.Gradient,
            Count = 8,
            Lifetime = 1.5,
            Parent = effectParent,
            ZIndex = 10
        })
    end

    scope:Observer(buttonStates.Pressing):onChange(function()
        if peek(buttonStates.Pressing) then
            buttonStates.Spring:addVelocity(-25)
        end
    end)
    scope:Observer(props.Claimed):onChange(function()
        if peek(props.Claimed) then
            shine(0.5)
            burst()
            claimSpring:addVelocity(25)
            effectTime:set(os.clock())
        end
    end)

    return button:set(scope:ButtonBase({
        Size = props.Size,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        DisableScaling = true,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Active = scope:Not(props.Locked, props.Claimed),

        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],
        [OnEvent("Activated")] = props[OnEvent("Activated")],

        Content = {

            scope:StyledBlock({
                Size = scope:Lerp(
                    scope:Lerp(
                        UDim2.new(1, -16, 1, -16),
                        scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 24, 1, 24), claimSpring),
                        intro
                    ),
                    UDim2.new(1, 24, 1, 12),
                    buttonStates.Spring
                ),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),

                Content = {
                    Header = scope:StyledBlock({
                        Size = UDim2.new(1, 0, 0, 36),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 6)
                            },
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local day = use(props.Day)
                                    return `Day {day}`
                                end),
                                TextSize = 18,
                                TextTransparency = 0.25,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Heavy)
                            }),
                            scope:Icon_26px({
                                Icon = scope:Switch(state)({
                                    Locked = Images.Icons_26px.Locked,
                                    Claimed = Images.Icons_26px.Check,
                                    Default = Images.Icons_26px.Gift
                                }),
                                ImageTransparency = scope:Switch(state)({
                                    Locked = 0.75,
                                    Claimed = 0.75,
                                    Default = 0
                                }),
                                LayoutOrder = 10,

                                [Keys.Tooltip] = state,

                                [Children] = scope:Switch(state)({
                                    Claimable = scope:New "UIGradient" {
                                        Color = scope:ScrollingGradient({
                                            ColorSequence = gradient,
                                            Keypoints = 3
                                        }),
                                        Rotation = 45
                                    }
                                })
                            })
                        },
                        Styling = {
                            scope:RoundFrame({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.Black,
                                CornerRadius = Parameters.CornerRadius,
                                CornerPosition = Vector2.new(0.5, 0)
                            })
                        }
                    }),
                    Content = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Vertical,
                        Padding = UDim.new(0, 2),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:ForPairs(
                                scope:StableKeys(props.Rewards),
                                function(use, scope: typeof(scope), index: number)
                                    local rewardEntry = scope:KeyOf(props.Rewards, index)
                                    local rewardStates = scope:RewardProcessor(rewardEntry)
                                    local textTransparency = scope:Switch(state)({
                                        Claimable = 0,
                                        Locked = 0.25,
                                        Default = 0.5
                                    })

                                    return index,
                                        scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 8),

                                            [Children] = {
                                                scope:StyledTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = rewardStates.Name,
                                                    TextSize = 20,
                                                    TextTransparency = textTransparency,
                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                    TextWrapped = true,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),

                                                    [Children] = scope:New "UIFlexItem" {
                                                        FlexMode = Enum.UIFlexMode.Fill
                                                    }
                                                }),
                                                scope:StyledTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                                        local amount = use(rewardStates.Amount) or 1
                                                        return Utils.formatNumber(amount) .. "x"
                                                    end),
                                                    TextSize = 20,
                                                    TextTransparency = textTransparency,
                                                    TextGradient = scope:Output(
                                                        Utils.overlay,
                                                        props.Gradient,
                                                        Colors.White,
                                                        0.5
                                                    ),
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                                })
                                            }
                                        })
                                end
                            )
                        },
                        Styling = {
                            Preview = scope:Block({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                ClipsDescendants = true,
                                ZIndex = 100,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0.15, 0),
                                        PaddingRight = UDim.new(0.15, 0)
                                    },
                                    scope:ForPairs(
                                        scope:StableKeys(props.Rewards),
                                        function(use, scope: typeof(scope), index: number)
                                            local rewardEntry = scope:KeyOf(props.Rewards, index)
                                            local rewardStates = scope:RewardProcessor(rewardEntry)

                                            return index,
                                                scope:New "Frame" {
                                                    Size = UDim2.fromOffset(16, 16),
                                                    BackgroundTransparency = 1,
                                                    LayoutOrder = index,
                                                    ZIndex = -index,

                                                    [Children] = {
                                                        scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Fill
                                                        },
                                                        scope:AssetIcon({
                                                            Size = scope:Lerp(
                                                                UDim2.fromOffset(120, 120),
                                                                UDim2.fromOffset(160, 160),
                                                                buttonStates.Spring
                                                            ),
                                                            Position = UDim2.fromScale(0.5, 0.5),
                                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                                            CameraOffset = Vector3.new(0, 0.5, 0),
                                                            CameraDistance = 8,
                                                            AssetStates = rewardStates,
                                                            HideText = true,
                                                            HasTooltip = true,

                                                            [Children] = scope:New "UIAspectRatioConstraint" {}
                                                        })
                                                    }
                                                }
                                        end
                                    )
                                }
                            }),
                            Gradient = scope:RoundFrame({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = scope:Lerp(0.75, 0.5, buttonStates.HoverSpring),
                                CornerRadius = Parameters.CornerRadius,
                                CornerPosition = Vector2.new(0.5, 1),

                                [Children] = scope:New "UIGradient" {
                                    Transparency = NumberSequence.new(0, 1),
                                    Color = gradient,
                                    Rotation = 90
                                }
                            }),
                            Shine = scope:RoundFrame({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = scope:Switch(state)({
                                    Default = 1,
                                    Claimable = 0.5
                                }),
                                CornerRadius = Parameters.CornerRadius,
                                CornerPosition = Vector2.new(0.5, 1),
                                ZIndex = 25,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = Parameters.CornerRadius
                                    },
                                    scope:New "UIGradient" {
                                        Color = gradient,
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 0),
                                            NumberSequenceKeypoint.new(0.33, 0.8),
                                            NumberSequenceKeypoint.new(0.66, 0.8),
                                            NumberSequenceKeypoint.new(1, 0)
                                        }),
                                        Rotation = 45
                                    }
                                }
                            }),
                            scope:Stroke({
                                Thickness = 4,
                                Inset = 4,
                                Transparency = 0.9,
                                Color = Colors.White,
                                CornerRadius = Parameters.CornerRadius,

                                [Children] = scope:New "UIGradient" {
                                    Transparency = NumberSequence.new(1, 0),
                                    Color = gradient,
                                    Rotation = 90
                                }
                            }),
                            scope:Switch(state)({
                                Claimable = scope:DirectionalSpecks({
                                    Size = UDim2.fromScale(1, 1),
                                    Position = UDim2.fromScale(0, 1),
                                    AnchorPoint = Vector2.yAxis,
                                    Gradient = gradient,
                                    Direction = Vector2.new(0, -1),
                                    SpawnSpan = 0,
                                    Count = 12,
                                    ClipsDescendants = true
                                })
                            })
                        },
                        Overlay = {
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(props.Locked) or use(props.Claimed) then
                                    local intro = scope:Intro(8)

                                    return scope:RoundFrame({
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundColor3 = Colors.Black,
                                        BackgroundTransparency = if use(props.Locked)
                                            then scope:Lerp(0.75, 1, buttonStates.HoverSpring)
                                            else 0.75,
                                        CornerRadius = Parameters.CornerRadius,
                                        CornerPosition = Vector2.new(0.5, 1),
                                        ZIndex = 10
                                    })
                                end
                            end),
                            scope:SparkleRing({
                                Size = UDim2.fromScale(1.25, 1.25),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Gradient = props.Gradient,
                                StartTime = effectTime,
                                Cleanup = false,
                                ZIndex = 20
                            })
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                },
                Styling = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = Colors.Black,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = Parameters.CornerRadius
                        },
                        scope:Stroke({
                            Thickness = 2,
                            Transparency = scope:Switch(state)({
                                Default = scope:Lerp(0.75, 0.25, buttonStates.HoverSpring),
                                Claimable = scope:Lerp(0.25, 0, buttonStates.HoverSpring)
                            }),
                            Color = Colors.White,
                            CornerRadius = Parameters.CornerRadius,

                            [Children] = scope:New "UIGradient" {
                                Color = gradient,
                                Rotation = 90
                            }
                        }),
                        scope:Stroke({
                            Thickness = 5,
                            CornerRadius = Parameters.CornerRadius,
                            ZIndex = -10
                        }),
                        HoverStroke = scope:Switch(state)({
                            Claimable = scope:HoverStroke({
                                Inset = -4,
                                Hovering = buttonStates.Hovering,
                                CornerRadius = Parameters.CornerRadius
                            })
                        })
                    }
                },
                Overlay = {
                    effectParent:set(scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1
                    })
                }
            })
        }
    }))
end
