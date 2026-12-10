local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    MilestoneRewards = require(Package.Components.Base.ScrollingFrame.MilestoneRewards),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    StyledEventDescription = require(Package.Components.Menu.EventView.Shared.StyledEventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    Chain = require(Package.Components.Effects.ScrollingBase.Chain),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    AssetModelProcessor = require(Package.Components.Processors.Asset.AssetModel),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = StyledBlock.Properties & {
    EventStates: EventProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventStates = props.EventStates
    local totalClears = scope:TKeyOf(eventStates.PlayerData, { "TotalClears" }, 0)

    local lootboxAsset = scope:TKeyOf(eventStates.Info, { "LootboxAsset" })
    local lootboxStates = scope:AssetDataProcessor({ Asset = lootboxAsset })

    -- Styling
    local intro = scope:Intro(6)
    local gradient = eventStates.Gradient

    -- Functions
    local function promptOpenChests()
        Actions.UseItem(peek(lootboxStates.Asset))
    end
    local function claimMilestone(milestone: number)
        Actions.FireEventReplica(peek(eventStates.EventId), "ClaimMilestones")
    end

    return scope:StyledBlock({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 24),
        LayoutOrder = 10,

        Content = {
            Header = scope:Block({
                Size = UDim2.fromOffset(800, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, -2),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 64),
                        PaddingBottom = UDim.new(0, 48),
                        PaddingLeft = UDim.new(0, 48),
                        PaddingRight = scope:InsetPadding(
                            "Right",
                            scope:Lerp(UDim.new(0, 128), UDim.new(0, 48), intro),
                            true
                        )
                    },
                    scope:FlowLabel({
                        Text = eventStates.Label,
                        TextSize = 28,
                        TextGradient = eventStates.ActiveGradient,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = eventStates.DisplayName,
                        TextSize = 56,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        LayoutOrder = 10
                    }),
                    TimerPadding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 12),
                        LayoutOrder = 15
                    },
                    Timer = scope:EventTimer({
                        EventStates = eventStates,
                        LayoutOrder = 20
                    }),
                    DescriptionPadding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 16),
                        LayoutOrder = 25
                    },
                    Description = scope:Computed(function(use, scope: typeof(scope))
                        if use(eventStates.HasDescriptions) then
                            return scope:StyledEventDescription({
                                EventStates = eventStates,
                                LayoutOrder = 30
                            })
                        end
                    end)
                }
            }),
            Content = scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 24),

                Content = {
                    scope:New "UIPadding" {
                        PaddingBottom = UDim.new(0, 24),
                        PaddingLeft = UDim.new(0, 24),
                        PaddingRight = UDim.new(0, 24)
                    },
                    SubFooter = scope:Computed(function(use, scope: typeof(scope))
                        if use(eventStates.HasSubFooter) then
                            return scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                Padding = UDim.new(0, 12),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingRight = scope:Lerp(UDim.new(0, 240), UDim.new(), intro)
                                    },
                                    ProgressDisplay = scope:Computed(function(use, scope: typeof(scope))
                                        if use(eventStates.ProgressDisplay) == "Progress" then
                                            return scope:ProgressDisplay(Utils.merge(props, {
                                                Size = UDim2.fromOffset(640, 20)
                                            }))
                                        end
                                    end),
                                    RemainingDisplay = scope:Computed(function(use, scope: typeof(scope))
                                        if use(eventStates.ProgressDisplay) == "Remaining" then
                                            return scope:RemainingDisplay(Utils.merge(props, {
                                                Size = UDim2.fromOffset(640, 0)
                                            }))
                                        end
                                    end)
                                }
                            })
                        end
                    end),
                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 24),
                        LayoutOrder = 20,

                        [Children] = {
                            Milestones = scope:StyledBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                LayoutOrder = 20,

                                Content = {
                                    Counter = scope:StyledBlock({
                                        AutomaticSize = Enum.AutomaticSize.X,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 12),

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 16),
                                                PaddingBottom = UDim.new(0, 16),
                                                PaddingLeft = UDim.new(0, 16),
                                                PaddingRight = UDim.new(0, 16)
                                            },
                                            scope:ThemedBlock({
                                                Size = UDim2.new(0, 160, 1, 0),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                Theme = "DarkGray",

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 16),
                                                        PaddingBottom = UDim.new(0, 16)
                                                    },
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = scope:Output(Utils.formatNumber, totalClears),
                                                        TextSize = 48,
                                                        TextGradient = gradient,
                                                        GradientRotation = 90
                                                    }),
                                                    scope:StyledTextLabel({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Text = "Total Bosses Defeated",
                                                        TextSize = 20,
                                                        TextTransparency = 0.25,
                                                        TextXAlignment = Enum.TextXAlignment.Center,
                                                        TextWrapped = true,
                                                        RichText = false,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        ),
                                                        LayoutOrder = 10
                                                    })
                                                }
                                            })
                                        },
                                        Styling = scope:RoundFrame({
                                            BackgroundColor3 = Colors.Black,
                                            BackgroundTransparency = 0.25,
                                            CornerRadius = Constants.CornerRadius.Block,
                                            CornerPosition = Vector2.new(0, 0.5)
                                        }),
                                        [Children] = scope:New "UIFlexItem" {
                                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                        }
                                    }),
                                    scope:MilestoneRewards({
                                        Value = totalClears,
                                        Rewards = scope:KeyOf(eventStates.Info, "Milestones"),
                                        ClaimedRewards = scope:KeyOf(eventStates.PlayerData, "ClaimedMilestones"),
                                        SlotSize = 100,
                                        Gradient = eventStates.Gradient,
                                        LayoutOrder = 10,

                                        OnClaim = claimMilestone,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    OpenChests = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(lootboxStates.HasAsset) then
                                            return
                                        end

                                        return scope:StyledBlock({
                                            AutomaticSize = Enum.AutomaticSize.X,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 12),
                                            LayoutOrder = 20,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 16),
                                                    PaddingBottom = UDim.new(0, 16),
                                                    PaddingLeft = UDim.new(0, 16),
                                                    PaddingRight = UDim.new(0, 16)
                                                },
                                                scope:DarkGrayButton({
                                                    Size = UDim2.new(0, 400, 1, 0),
                                                    Gradient = gradient,
                                                    InactiveGradient = Colors.Gradients.BrightRed,

                                                    [OnEvent("Activated")] = promptOpenChests,

                                                    Styling = scope:Block({
                                                        Size = UDim2.fromScale(1, 1),
                                                        AutomaticSize = Enum.AutomaticSize.None,
                                                        FillDirection = Enum.FillDirection.Horizontal,
                                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                                        Padding = UDim.new(0, 24),
                                                        ZIndex = 100,

                                                        [Children] = {
                                                            scope:New "UIPadding" {
                                                                PaddingLeft = UDim.new(0, 24),
                                                                PaddingRight = UDim.new(0, 24)
                                                            },
                                                            scope:AssetIcon({
                                                                Size = UDim2.fromOffset(128, 128),
                                                                Asset = lootboxStates.Asset,
                                                                TextSize = 32,
                                                                FontFace = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.ExtraBold
                                                                ),
                                                                ShineRays = true,
                                                                ShineGradient = gradient,

                                                                [Children] = {
                                                                    scope:StyledIconLabel({
                                                                        Position = UDim2.fromScale(0.5, 1),
                                                                        AnchorPoint = Vector2.new(0.5, 1),
                                                                        Icon = Images.Icons_26px.DownArrow,
                                                                        Label = "Owned",
                                                                        Text = scope:Output(
                                                                            Utils.formatNumber,
                                                                            lootboxStates.OwnedAmount
                                                                        ),
                                                                        BackgroundTransparency = 0.25,
                                                                        LayoutOrder = 20
                                                                    })
                                                                }
                                                            }),
                                                            scope:Block({
                                                                Size = UDim2.fromScale(1, 1),
                                                                AutomaticSize = Enum.AutomaticSize.None,
                                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                                ZIndex = 10,

                                                                [Children] = {
                                                                    scope:New "UIFlexItem" {
                                                                        FlexMode = Enum.UIFlexMode.Fill
                                                                    },
                                                                    scope:GlowTextLabel({
                                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                                        Text = lootboxStates.Name,
                                                                        TextSize = 32,
                                                                        TextGradient = lootboxStates.AssetGradient,
                                                                        GradientRotation = 90
                                                                    }),
                                                                    scope:StyledTextLabel({
                                                                        Size = UDim2.fromScale(1, 0),
                                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                                        Text = "Obtain by defeating Event Bosses in any non-competitive gamemode!",
                                                                        TextSize = 20,
                                                                        TextTransparency = 0.25,
                                                                        TextXAlignment = Enum.TextXAlignment.Left,
                                                                        TextWrapped = true,
                                                                        RichText = false,
                                                                        FontFace = Font.fromName(
                                                                            "Montserrat",
                                                                            Enum.FontWeight.Bold
                                                                        ),
                                                                        LayoutOrder = 10
                                                                    })
                                                                }
                                                            })
                                                        }
                                                    })
                                                })
                                            },
                                            Styling = scope:RoundFrame({
                                                BackgroundColor3 = Colors.Black,
                                                BackgroundTransparency = 0.25,
                                                CornerRadius = Constants.CornerRadius.Block,
                                                CornerPosition = Vector2.new(1, 0.5)
                                            }),
                                            [Children] = scope:New "UIFlexItem" {
                                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                            }
                                        })
                                    end)
                                },
                                Styling = scope:Output(eventStates.StyledFrame, scope, {
                                    Gradient = eventStates.ActiveGradient,
                                    HasDecal = false
                                }),
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    }),
                    Actions = scope:Computed(function(use, scope: typeof(scope))
                        if use(eventStates.HasFooter) then
                            return scope:EventActions({
                                EventStates = eventStates,
                                LayoutOrder = 30
                            })
                        end
                    end)
                },
                Styling = {
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0,
                        BackgroundColor3 = Colors.Black,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new(1, 0),
                            Rotation = 90
                        }
                    }
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        },
        Styling = {
            props.Styling,

            Models = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(1.25, 1, intro)
                    },
                    Model = scope:Computed(function(use, scope: typeof(scope))
                        local assetName = scope:KeyOf(eventStates.FeaturedAsset, "Asset")
                        local assetModel = scope:AssetModelProcessor(assetName, eventStates.FeaturedAsset)

                        return scope:New "Frame" {
                            Size = UDim2.fromOffset(1280, 640),
                            Position = UDim2.fromScale(0.2, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,

                            [Children] = {
                                scope:ViewportModel({
                                    Size = UDim2.fromOffset(640, 640),
                                    Position = UDim2.fromScale(0.5, 0.6),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Model = assetModel,
                                    Offset = scope:Computed(function(use, scope: typeof(scope))
                                        local intro = use(intro)
                                        local yPos = (1 - intro) * -1
                                        return CFrame.new(0, yPos, 0) * CFrame.fromOrientation(0, 0.25, 0)
                                    end),
                                    Scale = 1,
                                    Distance = scope:Lerp(6.5, 5.5, intro),
                                    LightColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 1, "Value"),
                                    LightBrightness = 0.25,
                                    FillColor = Colors.Black,
                                    FillTransparency = 1, -- 0.75,
                                    OutlineColor = Colors.Black,
                                    OutlineTransparency = 0,
                                    UseDeviceScale = true
                                })
                            }
                        }
                    end)
                }
            }
        },
        Overlay = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = intro
        },
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill,
                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
            }
        }
    })
end
