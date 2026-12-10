local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    CrowDecal = require(Package.Components.Decals.CrowDecal),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipeGradient = require(Package.Components.Effects.ShineSwipeGradient),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    BattlepassProcessor = require(Package.Components.Processors.Battlepass),
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    PremiumButton = require(Package.Components.Menu.Battlepass.Premium),
    LevelRewards = require(Package.Components.Menu.Battlepass.LevelRewards)
}

type Properties = {
    EventStates: EventProcessor.State,
    Intro: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- States
    local battlepassStates = scope:BattlepassProcessor({
        DataKey = "VillainInvasion"
    })

    -- Styling
    local intro = scope:Intro(6)

    return {
        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 32),
                PaddingBottom = UDim.new(0, 24),
                PaddingLeft = UDim.new(0, 24),
                PaddingRight = UDim.new(0, 24)
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = scope:Lerp(UDim.new(0, 64), UDim.new(), intro)
                    },
                    TimerPadding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 12),
                        LayoutOrder = 5
                    },
                    Timer = scope:EventTimer({
                        EventStates = eventStates,
                        Gradient = battlepassStates.Gradient
                    }),
                    scope:StyledBlock({
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, -24),
                        LayoutOrder = 10,
                        ZIndex = -10,

                        Content = {
                            scope:ShadowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Villain",
                                TextSize = 80,
                                TextGradient = battlepassStates.Gradient,
                                GradientRotation = 90,
                                StrokeThickness = 5,
                                ShadowOffset = Vector2.new(0, 4),
                                FontFace = Font.fromId(12187372175),
                                LayoutOrder = 10,

                                [Children] = scope:Sizeless({
                                    [Children] = {
                                        scope:SparkleDecal({
                                            Position = UDim2.fromScale(0, 0.5),
                                            AnchorPoint = Vector2.new(1, 0.5),
                                            MirrorYAxis = true,

                                            [Children] = scope:New "UIGradient" {
                                                Color = scope:Output(Utils.overlay, battlepassStates.Gradient),
                                                Rotation = 90
                                            }
                                        }),
                                        scope:SparkleDecal({
                                            Position = UDim2.fromScale(1, 0.5),
                                            AnchorPoint = Vector2.new(0, 0.5),
                                            MirrorXAxis = true,
                                            MirrorYAxis = true,

                                            [Children] = scope:New "UIGradient" {
                                                Color = scope:Output(Utils.overlay, battlepassStates.Gradient),
                                                Rotation = 90
                                            }
                                        })
                                    }
                                })
                            }),
                            scope:ShadowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Battlepass",
                                TextSize = 88,
                                TextGradient = battlepassStates.Gradient,
                                GradientRotation = 90,
                                StrokeThickness = 5,
                                ShadowOffset = Vector2.new(0, 4),
                                FontFace = Font.fromId(12187372175),
                                LayoutOrder = 10
                            })
                        },
                        Styling = {
                            scope:CrowDecal({
                                Size = scope:Lerp(UDim2.fromOffset(640, 640), UDim2.fromOffset(320, 320), intro),
                                Position = UDim2.fromScale(0, 0.45),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                ImageColor3 = Colors.DarkGray,
                                ImageGradient = battlepassStates.Gradient,
                                GradientRotation = 45,

                                [Children] = scope:CrowDecal({
                                    Size = UDim2.fromScale(1, 1),
                                    ImageTransparency = 0.5,

                                    [Children] = scope:ShineSwipeGradient({
                                        Gradient = battlepassStates.Gradient,
                                        Rotation = 45,
                                        Lifetime = 2
                                    })
                                })
                            })
                        }
                    }),
                    scope:FlowLabel({
                        Text = "Limited-Time Battlepass",
                        TextSize = 28,
                        TextGradient = scope:Output(Utils.overlay, battlepassStates.Gradient),
                        StrokeThickness = 4,
                        GradientRotation = 90,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 20
                    })
                }
            }),
            scope:BlackBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                BackgroundTransparency = 0.25,
                StrokeTransparency = 1,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    Header = scope:DarkGrayBlock({
                        Size = UDim2.new(1, 0, 0, 80),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 12),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 24),
                                PaddingRight = UDim.new(0, 16)
                            },
                            Level = scope:Block({
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,

                                [Children] = {
                                    scope:GlowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local level = use(battlepassStates.Level)
                                            local maxLevel = use(battlepassStates.MaxLevel)
                                            return `Level {level}{Utils.transparency(` / {maxLevel}`, 0.35)}`
                                        end),
                                        TextSize = 28,
                                        TextGradient = battlepassStates.Gradient,
                                        GradientRotation = 90
                                    }),
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local displayName = use(battlepassStates.Name)
                                            return `{displayName} Battlepass`
                                        end),
                                        TextSize = 18,
                                        TextTransparency = 0.50,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                    })
                                }
                            }),
                            Exp = scope:Block({
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:Block({
                                        Size = UDim2.new(1, 0, 0, 28),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,

                                        [Children] = {
                                            scope:MultiLabeledBar({
                                                Size = UDim2.new(1, 0, 0, 12),
                                                Gradient = battlepassStates.Gradient,
                                                BackgroundColor = Colors.Black,
                                                Progress = scope:Computed(function(use, scope: typeof(scope))
                                                    local expPerLevel = use(battlepassStates.ExpPerLevel)
                                                    local exp = use(battlepassStates.Exp) or 0
                                                    return exp / expPerLevel
                                                end),
                                                Labels = {
                                                    [1] = {
                                                        Text = "Battlepass EXP",
                                                        TextSize = 18,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    },
                                                    [2] = {
                                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                                            local expPerLevel = use(battlepassStates.ExpPerLevel)
                                                            local exp = use(battlepassStates.Exp) or 0
                                                            return `{Utils.formatNumber(exp)}/{Utils.formatNumber(
                                                                expPerLevel
                                                            )} EXP`
                                                        end),
                                                        TextSize = 18,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    }
                                                }
                                            })
                                        }
                                    }),
                                    Instruction = scope:SplitTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "Earn EXP by defeating enemies or completing quests!",
                                        TextSize = 18,
                                        TextTransparency = 0.50,
                                        TextWrapped = true,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 10
                                    })
                                }
                            }),
                            BuyLevels = scope:Block({
                                Padding = UDim.new(0, 8),
                                FillDirection = Enum.FillDirection.Horizontal,
                                LayoutOrder = 20,

                                [Children] = {
                                    scope:ForPairs(
                                        scope:StableKeys(battlepassStates.SkipProducts),
                                        function(use, scope: typeof(scope), index: number)
                                            local productName = scope:KeyOf(battlepassStates.SkipProducts, index)
                                            local productStates = scope:ProductProcessor({ Asset = productName })
                                            local amount = scope:KeyOf(productStates.Info, "RewardAmount")

                                            return index,
                                                scope:PrimaryButton({
                                                    Size = UDim2.fromOffset(180, 56),
                                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                                        local amount = use(amount) or 1
                                                        local suffix = if amount == 1 then "" else "s"
                                                        return `Buy {amount} Level{suffix}`
                                                    end),
                                                    TextSize = 22,
                                                    Gradient = battlepassStates.Gradient,
                                                    Disabled = battlepassStates.Maxed,
                                                    LayoutOrder = amount,

                                                    [Keys.Tooltip] = scope:Switch(battlepassStates.Maxed)({
                                                        [true] = "Battlepass Maxed"
                                                    }),

                                                    [OnEvent("Activated")] = function()
                                                        Actions.StorePurchaseProduct(peek(productName))
                                                    end
                                                })
                                        end
                                    )
                                }
                            })
                        }
                    }),
                    Content = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 12),

                        Content = {
                            Premium = scope:Block({
                                Size = UDim2.fromScale(0, 1),
                                AutomaticSize = Enum.AutomaticSize.X,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingBottom = UDim.new(0, 4),
                                        PaddingLeft = UDim.new(0, 4),
                                        PaddingRight = UDim.new(0, 4)
                                    },
                                    scope:PremiumButton({
                                        BattlepassStates = battlepassStates,

                                        [OnEvent("Activated")] = function()
                                            Actions.StorePurchaseProduct(peek(battlepassStates.PremiumProduct))
                                        end
                                    })
                                }
                            }),
                            scope:DarkGrayBlock({
                                Size = UDim2.fromScale(0, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Padding = UDim.new(0, 4),
                                LayoutOrder = 10,

                                Content = {
                                    scope:VirtualScroller({
                                        Size = UDim2.fromScale(1, 1),
                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                        ScrollBarImageColor3 = scope:KeyOf(
                                            battlepassStates.Gradient,
                                            "Keypoints",
                                            1,
                                            "Value"
                                        ),
                                        ScrollBarThickness = 12,

                                        ItemCount = battlepassStates.RewardCount,
                                        ItemHeight = 160,
                                        ItemPadding = 2,
                                        RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                                            return scope:LevelRewards({
                                                Level = index,
                                                BattlepassStates = battlepassStates,

                                                OnSkipLevel = function(missingLevels: number)
                                                    local levelValues = { 1, 10, 50 }

                                                    for index = #levelValues, 1, -1 do
                                                        local productId = peek(battlepassStates.SkipProducts)[index]
                                                        if not productId then
                                                            levelValues[index] = nil
                                                        end
                                                    end
                                                    for index, levels in levelValues do
                                                        if missingLevels > levels then
                                                            continue
                                                        end

                                                        local productId = peek(battlepassStates.SkipProducts)[index]
                                                        Actions.StorePurchaseProduct(productId)
                                                        break
                                                    end
                                                end,
                                                OnBuyPremium = function()
                                                    Actions.StorePurchaseProduct(peek(battlepassStates.PremiumProduct))
                                                end,
                                                OnRewardClaim = function(rewardType: string)
                                                    Actions.ClaimBattlepassReward(
                                                        peek(battlepassStates.DataKey),
                                                        peek(index),
                                                        rewardType
                                                    )
                                                end
                                            })
                                        end,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingBottom = UDim.new(0, 14)
                                            }
                                        }
                                    })
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        },

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                },
                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UISizeConstraint" {
                        MaxSize = Vector2.new(math.huge, 640)
                    }
                }
            })
        },
        FooterContent = {
            ClaimAll = scope:PrimaryButton({
                Size = UDim2.fromOffset(280, 72),
                Text = "Claim All",
                TextSize = 28,
                Gradient = Colors.Gradients.Green,
                Disabled = scope:Not(battlepassStates.HasClaimableReward),

                [OnEvent("Activated")] = function()
                    Actions.ClaimAllBattlepassRewards(peek(battlepassStates.DataKey))
                end
            })
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(1.25, 1, intro)
                    }
                }
            }
        }
    }
end
