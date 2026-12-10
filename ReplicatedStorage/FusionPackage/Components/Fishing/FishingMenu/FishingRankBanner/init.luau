local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local FishingRanks = Dependencies.Information.FishingRodInfo.FishingRanks
const DISPLAYED_STATS = {
    EventBoost = {
        DisplayName = "Fishing Currency Gain",
        Formatter = function(value: number)
            return `+{value}%`
        end,
        LayoutOrder = 1
    },
    AdditionalCurrency = {
        DisplayName = "Global Currency Drop",
        Formatter = function(value: number)
            return `+{value}`
        end,
        Tooltip = "Event Currency per clear of any non-event gamemode",
        LayoutOrder = 2
    },
    CurrencyCap = {
        DisplayName = "Max Daily Global Currency",
        Formatter = function(value: number)
            return `+{Utils.formatNumber(value)}`
        end,
        Tooltip = "Daily limit for Event Currency from non-event gamemodes",
        LayoutOrder = 3
    }
}

local Components = {
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Slider = require(Package.Components.Base.Slider),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    ButtonBase = require(Package.Components.Base.Button),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Burst = require(Package.Components.Effects.Burst),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TitleProcessor = require(Package.Components.Processors.Asset.Title),
    MinorStatLabel = require(Package.Components.Menu.UnitInventory.MinorStatLabel),
    RankDisplay = require(Package.Components.Fishing.FishingMenu.FishingRankBanner.RankDisplay)
}

type Properties = {
    FishingRank: Fusion.UsedAs<string>?,
    Disabled: Fusion.UsedAs<boolean>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local rankInfo = scope:KeyOf(FishingRanks.Ranks, props.FishingRank)
    local title = scope:KeyOf(rankInfo, "Title")
    local titleStates = scope:TitleProcessor({ Asset = title })

    local eventBoost = scope:TKeyOf(rankInfo, { "EventBoost" })
    local hasEventBoost = scope:IsGreaterThan(eventBoost, 0)

    local additionalCurrency = scope:TKeyOf(rankInfo, { "AdditionalCurrency" })
    local hasAdditionalCurrency = scope:IsGreaterThan(additionalCurrency, 0)

    -- Styling
    local _intro = scope:Intro(12)
    local shineParent = scope:Value()
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, nil, 1)
    local claimSpring = scope:Spring(scope:Value(0), 12)
    local gradient = scope:Switch(props.Disabled)({
        Default = titleStates.AssetGradient,
        [true] = Colors.Gradients.Grey
    })
    local primaryColor = scope:KeyOf(gradient, "Keypoints", 1, "Value")

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromOffset(320, 640),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Image = "rbxassetid://74305783630008",
            Gradient = gradient,
            Lifetime = 2,
            Rotation = 45,
            ZIndex = 4,
            Parent = shineParent
        })
    end
    shine()

    return button:set(scope:ButtonBase({
        Size = props.Size or UDim2.fromOffset(320, 640),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        DisableScaling = true,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        Content = {
            scope:New "UIScale" {
                Scale = scope:Lerp(1, 2, claimSpring)
            },

            scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = scope:Lerp(UDim.new(0, 16), UDim.new(0, 16), buttonStates.Spring),

                Content = {
                    scope:RankDisplay({
                        Size = scope:Lerp(UDim2.fromOffset(160, 160), UDim2.fromOffset(180, 180), buttonStates.Spring),
                        FishingRank = props.FishingRank,
                        Gradient = gradient,
                        Disabled = props.Disabled
                    }),
                    Benefits = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasEventBoost) then
                            return
                        end

                        return {
                            Label = scope:Block({
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Crown,

                                        [Children] = scope:New "UIGradient" {
                                            Color = gradient
                                        }
                                    }),
                                    scope:GlowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Rank Benefits",
                                        TextSize = 24,
                                        TextGradient = gradient,
                                        GradientRotation = 90,
                                        LayoutOrder = 10
                                    })
                                }
                            }),
                            Stats = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                Padding = UDim.new(0, 16),
                                Wraps = true,
                                LayoutOrder = 20,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 32),
                                        PaddingRight = UDim.new(0, 32)
                                    },
                                    EventBoost = scope:MinorStatLabel({
                                        Stat = "EventBoost",
                                        DisplayName = "Currency Gain",
                                        Value = scope:Computed(function(use)
                                            local rankInfo = use(rankInfo) or {}
                                            local eventBoost = rankInfo.EventBoost or 0
                                            return `+{eventBoost}%`
                                        end),
                                        StrokeColor = primaryColor,
                                        StrokeTransparency = 0.9
                                    }),
                                    AdditionalCurrency = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(hasAdditionalCurrency) then
                                            return
                                        end

                                        return scope:ThemedBlock({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Theme = "FutureGray",
                                            StrokeColor = primaryColor,
                                            StrokeTransparency = 0.9,
                                            LayoutOrder = 10,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 12),
                                                    PaddingRight = UDim.new(0, 12),
                                                    PaddingTop = UDim.new(0, 8),
                                                    PaddingBottom = UDim.new(0, 8)
                                                },
                                                scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = scope:Computed(function(use)
                                                        local rankInfo = use(rankInfo) or {}
                                                        local additionalCurrency = rankInfo.AdditionalCurrency
                                                        local currencyCap = rankInfo.CurrencyCap
                                                        local formattedCurrency =
                                                            Utils.transparency(additionalCurrency, 0)
                                                        local formattedCap =
                                                            Utils.transparency(Utils.formatNumber(currencyCap), 0)
                                                        return `Earn +{formattedCurrency} event currency from winning any non-event gamemode, up to {formattedCap} per day!`
                                                    end),
                                                    TextSize = 18,
                                                    TextTransparency = 0.25,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                    TextWrapped = true,
                                                    LayoutOrder = 2
                                                })
                                            }
                                        })
                                    end)
                                }
                            })
                        }
                    end)
                },
                Styling = {
                    Hover = scope:New "ImageLabel" {
                        Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 24, 1, 16), buttonStates.Spring),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = "rbxassetid://74305783630008",
                        ImageTransparency = scope:Lerp(1, 0.85, buttonStates.HoverSpring),
                        ZIndex = 100,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = gradient,
                                Rotation = 45
                            },
                            ShineBanner = scope:New "ImageLabel" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://74305783630008",
                                ImageTransparency = 0.75,
                                ZIndex = 100,

                                [Children] = {
                                    scope:GradientShine({
                                        Color = scope:ScrollingGradient({
                                            ColorSequence = gradient
                                        }),
                                        Speed = 0.2,
                                        Interval = 1,
                                        Rotation = 45
                                    })
                                }
                            },
                            Banner = shineParent:set(scope:New "ImageLabel" {
                                Size = UDim2.new(1, 128, 1, 128),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://114186230466302",

                                [Children] = scope:New "UIGradient" {
                                    Color = gradient,
                                    Rotation = 45
                                }
                            })
                        }
                    },
                    scope:Shine({
                        Size = UDim2.fromScale(2, 2),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Gradient = gradient,
                        Transparency = 0.5,
                        ZIndex = -100,

                        [Children] = scope:New "UIAspectRatioConstraint" {}
                    })
                }
            })
        }
    }))
end
