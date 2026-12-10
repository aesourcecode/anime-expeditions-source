local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local BattlepassProcessor = require(Package.Components.Processors.Battlepass)
local Components = {
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Menu = require(Package.Components.Base.Menu),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Shine = require(Package.Components.Effects.Shine),
    Burst = require(Package.Components.Effects.Burst),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    BattlepassProcessor = require(Package.Components.Processors.Battlepass),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    PremiumButton = require(Package.Components.Menu.Battlepass.Premium)
}

type Properties = {
    Level: Fusion.UsedAs<number>,
    BattlepassStates: BattlepassProcessor.State,
    OnRewardClaim: (rewardType: string) -> (),
    RewardTiers: { string }?,
    OnSkipLevel: (missingLevels: number) -> (),
    OnBuyPremium: () -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local battlepassStates = props.BattlepassStates

    -- States
    local rewards = scope:KeyOf(battlepassStates.Rewards, props.Level)
    local levelsUntilUnlock = scope:Computed(function(use, scope: typeof(scope))
        local requiredLevel = use(props.Level) or 0
        local currentLevel = use(battlepassStates.Level) or 0
        return math.max(requiredLevel - currentLevel, 0)
    end)
    local isLevelLocked = scope:IsGreaterThan(levelsUntilUnlock, 0)

    -- Styling States
    local _intro = scope:Intro(15)

    local isOdd = scope:Computed(function(use, scope: typeof(scope))
        local level = use(props.Level) or 0
        return level % 2 == 1
    end)

    return scope:Block({
        Size = UDim2.new(0, 160, 1, 0),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Vertical,
        Padding = UDim.new(0, 2),

        [Children] = {
            scope:StyledBlock({
                Size = UDim2.new(1, 0, 0, 28),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,

                Content = {
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local level = use(props.Level)
                            return `Lvl {level}`
                        end),
                        TextSize = 18,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    })
                },
                Styling = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.DarkGray,
                    BackgroundTransparency = scope:Switch(isOdd)({
                        [false] = 0.8,
                        [true] = 0.6
                    })
                }
            }),
            scope:ForPairs(
                props.RewardTiers or { "Free", "Premium" },
                function(use, scope: typeof(scope), index: number, rewardTier: string)
                    local rewardEntry = scope:KeyOf(rewards, rewardTier)
                    local isClaimed =
                        scope:KeyOf(battlepassStates.ClaimHistory, rewardTier, scope:ToString(props.Level))
                    local claimSpring = scope:Spring(scope:Value(0), 12, 0.5)

                    local slot = scope:Value()
                    local effectTime = scope:Value()

                    local isTierLocked = scope:Computed(function(use, scope: typeof(scope))
                        return rewardTier == "Premium" and not use(battlepassStates.Premium)
                    end)

                    scope:Observer(isClaimed):onChange(function()
                        if peek(isClaimed) then
                            claimSpring:addVelocity(10)
                            effectTime:set(os.clock())
                        end
                    end)

                    return index,
                        scope:StyledBlock({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            LayoutOrder = index,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 24),
                                    PaddingRight = UDim.new(0, 24),
                                    PaddingTop = UDim.new(0, 12),
                                    PaddingBottom = UDim.new(0, 12)
                                },
                                slot:set(scope:RewardSlot({
                                    Size = UDim2.fromScale(1, 1),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    RewardEntry = rewardEntry,
                                    Disabled = scope:Or(isLevelLocked, isTierLocked),
                                    Claimed = isClaimed,

                                    [OnEvent("Activated")] = function()
                                        if peek(isClaimed) then
                                            return
                                        end
                                        if peek(isTierLocked) then
                                            props.OnBuyPremium()
                                        elseif peek(isLevelLocked) then
                                            local levelsUntilUnlock = peek(levelsUntilUnlock)
                                            props.OnSkipLevel(levelsUntilUnlock)
                                        else
                                            props.OnRewardClaim(rewardTier)
                                        end
                                    end,

                                    [Children] = {
                                        scope:New "UIScale" {
                                            Scale = scope:Lerp(1, 1.5, claimSpring)
                                        },
                                        scope:SparkleRing({
                                            Size = UDim2.fromScale(1.75, 1.75),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Gradient = battlepassStates.Gradient,
                                            StartTime = effectTime,
                                            Cleanup = false,
                                            ZIndex = 20
                                        })
                                    }
                                }))
                            },
                            Styling = {
                                OddFill = scope:Computed(function(use, scope: typeof(scope))
                                    if use(isOdd) then
                                        return scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.DarkerGray,
                                            BackgroundTransparency = scope:Switch(rewardTier)({
                                                Free = 0.8,
                                                Premium = 0.35
                                            })
                                        }
                                    end
                                end),
                                Gradient = scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = scope:Switch(rewardTier)({
                                        Free = 1,
                                        Premium = scope:Switch(isOdd)({
                                            [false] = 0.8,
                                            [true] = 0.6
                                        })
                                    }),
                                    ClipsDescendants = true,
                                    ZIndex = 10,

                                    [Children] = {
                                        scope:New "UIGradient" {
                                            Color = battlepassStates.Gradient,
                                            Transparency = NumberSequence.new(0.75, 0),
                                            Rotation = 90
                                        },
                                        Shadow = scope:New "ImageLabel" {
                                            Size = UDim2.fromScale(2.5, 2.5),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            BackgroundTransparency = 1,
                                            Image = Images.SoftGlow,
                                            ImageColor3 = Colors.Black,
                                            ZIndex = 10
                                        }
                                    }
                                },
                                scope:Stroke({
                                    Thickness = 2,
                                    Inset = 2,
                                    Color = scope:Switch(rewardTier)({
                                        Free = Colors.DarkerGray,
                                        Premium = Colors.White
                                    }),
                                    Transparency = scope:Switch(rewardTier)({
                                        Free = 0,
                                        Premium = 0.75
                                    }),
                                    ZIndex = 10,

                                    [Children] = {
                                        scope:New "UIGradient" {
                                            Color = scope:Switch(rewardTier)({
                                                Free = Colors.Gradients.SolidWhite,
                                                Premium = battlepassStates.Gradient
                                            }),
                                            Transparency = scope:Switch(rewardTier)({
                                                Free = NumberSequence.new(0.5, 0),
                                                Premium = NumberSequence.new(0.75, 0)
                                            }),
                                            Rotation = 90
                                        }
                                    }
                                }),

                                Shine = scope:Computed(function(use, scope: typeof(scope))
                                    if use(rewardTier) == "Premium" then
                                        return {
                                            scope:Stroke({
                                                Thickness = 2,
                                                Inset = 2,
                                                Color = Colors.White,
                                                Transparency = 0.75,
                                                ZIndex = 10,

                                                [Children] = {
                                                    scope:GradientShine({
                                                        Color = battlepassStates.Gradient,
                                                        Interval = 2,
                                                        Speed = 0.5,
                                                        Rotation = -90
                                                    })
                                                }
                                            }),
                                            scope:ShineSwipe({
                                                Size = UDim2.fromScale(1, 1),
                                                Gradient = battlepassStates.Gradient,
                                                BackgroundTransparency = 0.85,
                                                Lifetime = 1,
                                                Rotation = -90,
                                                ZIndex = 10
                                            })
                                        }
                                    end
                                end)
                            },

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }
                        })
                end
            )
        }
    })
end
