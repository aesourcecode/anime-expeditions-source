local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Menu = require(Package.Components.Base.Menu),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    BattlepassProcessor = require(Package.Components.Processors.Battlepass),
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    PremiumButton = require(Package.Components.Menu.Battlepass.Premium),
    LevelRewards = require(Package.Components.Menu.Battlepass.LevelRewards)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States

    -- Styling States
    local component = scope:Value()
    local _intro = scope:Intro(12)

    -- Processors
    local battlepassStates = scope:BattlepassProcessor({
        DataKey = Dependencies.Information.Battlepass.CurrentSeason
    })

    -- Functions

    return component:set(scope:Menu({
        Size = Constants.Size.Menu,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Battlepass",
        Gradient = battlepassStates.Gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            Actions.ToggleMenu("Battlepass")
        end,

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            Padding = UDim.new(0, 2),

            [Children] = {
                Header = scope:StyledBlock({
                    Size = UDim2.new(1, 0, 0, 80),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 16),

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
                                            BackgroundColor = Colors.DarkerGray,
                                            Progress = scope:Computed(function(use, scope: typeof(scope))
                                                local expPerLevel = use(battlepassStates.ExpPerLevel)
                                                local exp = use(battlepassStates.Exp) or 0
                                                return exp / expPerLevel
                                            end),
                                            Labels = {
                                                [1] = {
                                                    Text = "Battlepass EXP",
                                                    TextSize = 18,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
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
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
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
                                    TextXAlignment = Enum.TextXAlignment.Center,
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
                                                    return `+{amount} Level{suffix}`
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
                    },
                    Styling = {}
                }),
                Content = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,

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
                        scope:Block({
                            Size = UDim2.fromScale(0, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Padding = UDim.new(0, 4),
                            LayoutOrder = 10,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                Rewards = scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 0),
                                    BackgroundTransparency = 1,

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        },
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
                                                        Actions.StorePurchaseProduct(
                                                            peek(battlepassStates.PremiumProduct)
                                                        )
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
                                        }),
                                        scope:New "Frame" {
                                            Size = UDim2.new(1, 0, 0, 14),
                                            Position = UDim2.fromScale(0, 1),
                                            AnchorPoint = Vector2.yAxis,
                                            BackgroundColor3 = Colors.DarkerGray,
                                            BackgroundTransparency = 0.5,
                                            ZIndex = -10
                                        }
                                    }
                                },
                                Footer = scope:StyledBlock({
                                    Size = UDim2.new(1, 0, 0, 80),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    LayoutOrder = 10,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingRight = UDim.new(0, 16)
                                        },
                                        scope:PrimaryButton({
                                            Size = UDim2.fromOffset(240, 56),
                                            Text = "Claim All",
                                            TextSize = 22,
                                            Gradient = Colors.Gradients.Green,
                                            Disabled = scope:Not(battlepassStates.HasClaimableReward),

                                            [OnEvent("Activated")] = function()
                                                Actions.ClaimAllBattlepassRewards(peek(battlepassStates.DataKey))
                                            end
                                        })
                                    }
                                })
                            }
                        })
                    },

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }
                })
            }
        })
    }))
end
