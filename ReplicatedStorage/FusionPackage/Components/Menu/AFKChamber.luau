local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    LockCamera = require(Package.Components.Camera.LockCamera),
    Checkered = require(Package.Components.Patterns.Checkered),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    LogoVector = require(Package.Components.Decals.LogoVector),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    RewardProcessor = require(Package.Components.Processors.Reward),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    AFKChamberProcessor = require(Package.Components.Processors.AFKChamber),
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat),
    GamepassButton = require(Package.Components.Menu.Store.GamepassButton),
    PremiumButton = require(Package.Components.Menu.Store.PremiumButton),
    GamemodeBanner = require(Package.Components.Menu.PartyView.GamemodeBanner),
    StorySelection = require(Package.Components.Menu.Story)
}

type Properties = {
    Parent: Fusion.Child?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local chamberStates = scope:AFKChamberProcessor()
    local isSelectingStage = scope:Value(false)

    local mapStates = chamberStates.MapStates
    local filteredRewards = scope:Computed(function(use, scope: typeof(scope))
        local blacklistedRewards = Dependencies.Information.AFKChamber.RewardBlacklist
        local rewards = use(mapStates.Rewards) or {}
        local output = {}

        for _, rewardEntry: Types.RewardEntry in rewards do
            if blacklistedRewards[rewardEntry.Asset] then
                continue
            end
            table.insert(output, rewardEntry)
        end
        return output
    end)

    scope:LockCamera()

    -- Styling
    local intro = scope:Intro(12)
    local component = scope:Value()
    local inputPosition = scope:InputPosition(component)
    local deviceScale = scope:DeviceScale(nil, 1.15)

    local gradient = Colors.Gradients.Yen
    local textGradient = Colors.Gradients.White

    -- Functions
    local function onReturnToLobby()
        Actions.AFKChamber_ReturnToLobby()
    end
    local function onSelectStage(queueData: Types.QueueData)
        Actions.AFKChamber_SelectStage(queueData)
    end

    return {
        AFKChamber = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,

            [Children] = component:set(scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                VerticalFlex = Enum.UIFlexAlignment.SpaceBetween,
                Padding = UDim.new(0, 24),
                Parent = props.Parent,

                Content = scope:Computed(function(use, scope: typeof(scope))
                    if not use(isSelectingStage) then
                        return {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 48)
                            },
                            Text = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "AFK Chamber",
                                        TextSize = 64,
                                        TextGradient = gradient,
                                        LayoutOrder = 10
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "Stay online to auto-clear Story stages you've defeated before!\nThe lower your clear time was, the FASTER your reward gain!",
                                        TextSize = 24,
                                        TextTransparency = 0.25,
                                        TextWrapped = true,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 20
                                    })
                                }
                            }),
                            Content = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 24),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                    },
                                    scope:Block({
                                        Size = UDim2.fromOffset(800, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 24),
                                        LayoutOrder = 20,

                                        [Children] = {
                                            scope:BlackBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Padding = UDim.new(0, 16),

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 16),
                                                        PaddingBottom = UDim.new(0, 16),
                                                        PaddingLeft = UDim.new(0, 16),
                                                        PaddingRight = UDim.new(0, 16)
                                                    },
                                                    Header = scope:FlowLabel({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Text = "Selected Stage",
                                                        TextSize = 24,
                                                        TextGradient = gradient,
                                                        Icon = Images.Icons_26px.Stats,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    }),
                                                    Content = scope:Block({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Padding = UDim.new(0, 8),
                                                        LayoutOrder = 10,

                                                        [Children] = {
                                                            Banner = {
                                                                scope:GamemodeBanner({
                                                                    QueueData = chamberStates.SelectedStage
                                                                }),
                                                                scope:Block({
                                                                    Size = UDim2.fromScale(1, 0),
                                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                                    HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                                                    Padding = UDim.new(0, 8),
                                                                    LayoutOrder = 10,

                                                                    [Children] = {
                                                                        scope:DarkGrayLabel({
                                                                            Label = Constants.StatDisplayNames.FastestTime,
                                                                            Text = scope:FormattedStat({
                                                                                Stat = "FastestTime",
                                                                                Value = mapStates.FastestTime
                                                                            })
                                                                        }),
                                                                        scope:DarkGrayLabel({
                                                                            Label = "Time Multiplier",
                                                                            Text = scope:FormattedStat({
                                                                                Stat = "TimeMultiplier",
                                                                                Value = chamberStates.TimeMultiplier
                                                                            }),
                                                                            LayoutOrder = 10
                                                                        }),
                                                                        scope:DarkGrayLabel({
                                                                            Label = "Reward Time",
                                                                            Text = scope:FormattedStat({
                                                                                Stat = "FastestTime",
                                                                                Value = chamberStates.RewardInterval
                                                                            }),
                                                                            LayoutOrder = 20
                                                                        })
                                                                    }
                                                                })
                                                            },
                                                            PossibleRewards = scope:StyledVirtualScroller({
                                                                BackgroundTransparency = 1,
                                                                Rewards = filteredRewards,
                                                                SlotSize = 80,
                                                                ItemHeight = 72,
                                                                ScrollingDirection = Enum.ScrollingDirection.X,
                                                                ScrollingFrameConstructor = Components.RewardScroller,
                                                                CornerRadius = UDim.new(0, 8),
                                                                LayoutOrder = 20
                                                            })
                                                        }
                                                    })
                                                }
                                            }),
                                            scope:BlackBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Padding = UDim.new(0, 16),
                                                LayoutOrder = 10,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 16),
                                                        PaddingBottom = UDim.new(0, 16),
                                                        PaddingLeft = UDim.new(0, 16),
                                                        PaddingRight = UDim.new(0, 16)
                                                    },
                                                    scope:FlowLabel({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Text = "Session Rewards",
                                                        TextSize = 24,
                                                        TextGradient = gradient,
                                                        Icon = Images.Icons_26px.Gift,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    }),
                                                    GainedRewards = scope:StyledVirtualScroller({
                                                        BackgroundTransparency = 1,
                                                        Rewards = chamberStates.GainedRewards,
                                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                                        ScrollingFrameConstructor = Components.RewardScroller,
                                                        CornerRadius = UDim.new(0, 8),
                                                        LayoutOrder = 50
                                                    }),
                                                    NextReward = scope:MultiLabeledBar({
                                                        Size = UDim2.new(1, 0, 0, 12),
                                                        Gradient = gradient,
                                                        Progress = scope:Computed(function(use, scope: typeof(scope))
                                                            local nextRewardTime = use(chamberStates.NextRewardTime)
                                                                or 1
                                                            local rewardInterval = use(chamberStates.RewardInterval)
                                                                or 1
                                                            return 1 - nextRewardTime / rewardInterval
                                                        end),
                                                        BackgroundColor = Colors.DarkerGray,
                                                        LayoutOrder = 55,

                                                        Labels = {
                                                            [1] = {
                                                                Text = "Next Reward",
                                                                TextSize = 20,
                                                                FontFace = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.ExtraBold
                                                                )
                                                            },
                                                            [2] = {
                                                                Text = scope:Output(
                                                                    Utils.formatTime,
                                                                    chamberStates.NextRewardTime,
                                                                    2,
                                                                    "Short"
                                                                ),
                                                                TextSize = 20,
                                                                FontFace = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.ExtraBold
                                                                )
                                                            }
                                                        }
                                                    })
                                                }
                                            })
                                        }
                                    }),
                                    scope:Block({
                                        Size = UDim2.fromOffset(440, 0),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        VerticalFlex = Enum.UIFlexAlignment.Fill,
                                        Padding = UDim.new(0, 24),
                                        LayoutOrder = 20,

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                            },
                                            VIP = scope:Computed(function(use, scope: typeof(scope))
                                                local productStates = scope:ProductProcessor({
                                                    Asset = "VipGamepass"
                                                })
                                                local chamberBoost =
                                                    scope:KeyOf(productStates.Effects, "AFKChamberBoost")

                                                return scope:GamepassButton({
                                                    Size = UDim2.new(1, 0, 0, 0),
                                                    ProductStates = productStates,
                                                    Tag = scope:Output(
                                                        string.format,
                                                        "Earn rewards %i%% faster!",
                                                        chamberBoost
                                                    ),
                                                    Shining = true
                                                })
                                            end),
                                            Premium = scope:Computed(function(use, scope: typeof(scope))
                                                local productStates = scope:ProductProcessor({
                                                    Asset = "RobloxPremium"
                                                })
                                                local chamberBoost =
                                                    scope:KeyOf(productStates.Effects, "AFKChamberBoost")

                                                return scope:PremiumButton({
                                                    Size = UDim2.new(1, 0, 0, 0),
                                                    Tag = scope:Output(
                                                        string.format,
                                                        "Earn rewards %i%% faster!",
                                                        chamberBoost
                                                    ),
                                                    Shining = true,
                                                    LayoutOrder = 10
                                                })
                                            end)
                                        }
                                    })
                                }
                            }),
                            Footer = scope:ScreenFooter({
                                Actions = {
                                    SelectStage = {
                                        Size = UDim2.new(0, 300, 0, 80),
                                        Text = "Select Stage",
                                        TextSize = 26,
                                        Gradient = Colors.Gradients.Yellow,

                                        [OnEvent("Activated")] = function()
                                            isSelectingStage:set(true)
                                        end
                                    },
                                    Return = {
                                        Size = UDim2.new(0, 300, 0, 80),
                                        Text = "Return to Lobby",
                                        TextSize = 26,
                                        Gradient = Colors.Gradients.Grey,
                                        LayoutOrder = 10,

                                        [OnEvent("Activated")] = onReturnToLobby
                                    }
                                }
                            })
                        }
                    end
                end),
                Styling = scope:Computed(function(use, scope: typeof(scope))
                    if not use(isSelectingStage) then
                        return {
                            scope:Image({
                                Size = UDim2.fromScale(1, 1),
                                Image = "rbxassetid://86113802435183",
                                ImageTransparency = 0.85,
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = 0,
                                ScaleType = Enum.ScaleType.Crop,
                                ZIndex = -100
                            }),
                            -- scope:Frame { Size = UDim2.fromScale(1, 1),
                            -- BackgroundColor3 = Colors.Black, BackgroundTransparency =
                            -- 0, ZIndex = -90,

                            --  [Children] = scope:New "UIGradient" { Transparency =
                            --  NumberSequence.new(1, 0), Rotation = 90, }, },
                            scope:Checkered({
                                ImageColor3 = Colors.White,
                                ImageTransparency = 0.9,

                                [Children] = scope:New "UIGradient" {
                                    Color = gradient,
                                    Transparency = NumberSequence.new(1, 0),
                                    Rotation = 90
                                }
                            }),
                            scope:Shine({
                                Size = scope:Lerp(UDim2.fromScale(2, 2), UDim2.fromScale(2, 2), intro),
                                Position = UDim2.fromScale(0.5, 0.0),
                                AnchorPoint = Vector2.new(0.5, 0.7),
                                Transparency = scope:Lerp(1, 0.75, intro),
                                Gradient = gradient,
                                ZIndex = 10,

                                [Children] = scope:New "UIAspectRatioConstraint" {}
                            }),
                            Layer1 = scope:New "Frame" {
                                Size = UDim2.fromScale(1.1, 1.1),
                                Position = scope:Computed(function(use, scope: typeof(scope))
                                    local inputPosition = use(inputPosition) or Vector2.zero
                                    return UDim2.fromScale(0.5 + inputPosition.X * 0.05, 0.5 + inputPosition.Y * 0.05)
                                end),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,

                                [Children] = {
                                    scope:New "UIScale" {
                                        Scale = scope:Lerp(2, 1, intro)
                                    },
                                    scope:Frame({
                                        Size = UDim2.new(0, 640, 1.5, 0),
                                        Rotation = 45,
                                        Position = UDim2.fromScale(0.05, 0.1),
                                        AnchorPoint = Vector2.new(0.5, 0.6),
                                        BackgroundTransparency = scope:Lerp(1, 0.9, intro),
                                        ZIndex = -10,

                                        [Children] = scope:New "UIGradient" {
                                            Color = gradient,
                                            Transparency = NumberSequence.new(1, 0),
                                            Rotation = 90
                                        }
                                    }),
                                    scope:Frame({
                                        Size = UDim2.new(0, 640, 1.5, 0),
                                        Rotation = -45,
                                        Position = UDim2.fromScale(0.95, 0.1),
                                        AnchorPoint = Vector2.new(0.5, 0.6),
                                        BackgroundTransparency = scope:Lerp(1, 0.9, intro),
                                        ZIndex = -10,

                                        [Children] = scope:New "UIGradient" {
                                            Color = gradient,
                                            Transparency = NumberSequence.new(1, 0),
                                            Rotation = 90
                                        }
                                    })
                                }
                            },
                            Layer2 = scope:New "Frame" {
                                Size = UDim2.fromScale(1.05, 1.05),
                                Position = scope:Computed(function(use, scope: typeof(scope))
                                    local inputPosition = use(inputPosition) or Vector2.zero
                                    return UDim2.fromScale(0.5 + inputPosition.X * 0.025, 0.5 + inputPosition.Y * 0.025)
                                end),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,

                                [Children] = {
                                    scope:New "UIScale" {
                                        Scale = scope:Lerp(1.5, 1, intro)
                                    },
                                    scope:Frame({
                                        Size = UDim2.new(0, 640, 1.5, 0),
                                        Rotation = 30,
                                        Position = UDim2.fromScale(0, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.6),
                                        BackgroundTransparency = scope:Lerp(1, 0.9, intro),
                                        ZIndex = -10,

                                        [Children] = scope:New "UIGradient" {
                                            Color = gradient,
                                            Transparency = NumberSequence.new(1, 0),
                                            Rotation = 90
                                        }
                                    }),
                                    scope:Frame({
                                        Size = UDim2.new(0, 640, 1.5, 0),
                                        Rotation = -30,
                                        Position = UDim2.fromScale(1, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.6),
                                        BackgroundTransparency = scope:Lerp(1, 0.9, intro),
                                        ZIndex = -10,

                                        [Children] = scope:New "UIGradient" {
                                            Color = gradient,
                                            Transparency = NumberSequence.new(1, 0),
                                            Rotation = 90
                                        }
                                    })
                                }
                            },
                            scope:Image({
                                Size = UDim2.fromScale(1, 1),
                                Image = Images.VignetteOverlay,
                                ImageColor3 = Colors.Black,
                                ZIndex = 100
                            }),
                            scope:DirectionalSpecks({
                                Gradient = scope:Output(Utils.overlay, gradient),
                                Direction = Vector2.yAxis,
                                Transparency = 0,
                                Count = 16,
                                ClipsDescendants = true
                            })
                        }
                    end
                end),
                [Children] = {
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill,
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    }
                }
            }))
        }),
        MapSelection = scope:Computed(function(use, scope: typeof(scope))
            if use(isSelectingStage) then
                return scope:StorySelection({
                    OnSelect = function(queueData: Types.QueueData)
                        onSelectStage(queueData)
                        isSelectingStage:set(false)
                    end,
                    OnClose = function()
                        isSelectingStage:set(false)
                    end,
                    HideExtraActs = true
                })
            end
        end)
    }
end
