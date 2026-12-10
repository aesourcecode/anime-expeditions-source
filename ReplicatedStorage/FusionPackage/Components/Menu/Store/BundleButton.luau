local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local RenderContext = require(Package.Utils.RenderContext)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ButtonBase = require(Package.Components.Base.Button)
local ProductProcessor = require(Package.Components.Processors.Asset.Product)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Sizeless = require(Package.Components.Base.Sizeless),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ButtonBase = require(Package.Components.Base.Button),
    CheckBox = require(Package.Components.Base.Button.CheckBox),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    BannerModel = require(Package.Components.Base.ModelDisplay.Banner),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    DarkTag = require(Package.Components.Labels.DarkTag),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    Checkered = require(Package.Components.Patterns.Checkered),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Shine = require(Package.Components.Effects.Shine),
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    ProductTimerProcessor = require(Package.Components.Processors.Asset.ProductTimer),
    ProductDecal = require(Package.Components.Menu.Store.ProductDecal)
}

type Properties = ButtonBase.Properties & {
    ProductStates: ProductProcessor.State?,
    ProductId: Fusion.UsedAs<number>,
    Shining: Fusion.UsedAs<boolean>?,
    DisplayDisabled: Fusion.UsedAs<boolean>?,
    ContentScale: Fusion.UsedAs<number>?,
    OnGift: (product: string, productId: number) -> (),
    OnPreview: (product: string, productId: number) -> (),
    OnPurchase: (product: string, productId: number) -> ()
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 330),
    CornerRadius = UDim.new(0, 8),
    DisableScaling = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local renderContext = RenderContext.get(scope)
    local productStates = props.ProductStates or scope:ProductProcessor(props)

    -- States
    local timerStates = scope:ProductTimerProcessor({ AssetStates = productStates })
    local featuredReward = scope:KeyOf(productStates.FeaturedRewards, 1)
    local hasFeaturedReward = scope:IsValid(featuredReward)
    local isDisplayEnabled = scope:And(hasFeaturedReward, scope:Not(props.DisplayDisabled))
    local hasOriginalPrice = scope:IsValid(productStates.OriginalPrice)
    local showPriceValue = scope:TKeyOf(productStates.Info, { "ShowPriceValue" })

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, 25)
    local contentScale = props.ContentScale or 1

    local rewardScrollingFrame = if renderContext then scope:Value() else nil
    if renderContext then
        local function resetRewardScroll()
            local scrollingFrame = peek(rewardScrollingFrame)
            if scrollingFrame then
                scrollingFrame.CanvasPosition = Vector2.zero
            end
        end

        scope:Observer(renderContext.Generation):onChange(resetRewardScroll)
        scope:Observer(productStates.Asset):onChange(resetRewardScroll)
        scope:Observer(rewardScrollingFrame):onChange(resetRewardScroll)
    end

    -- Functions
    local function onPurchase()
        if not peek(productStates.IsPolicyEligible) then
            return
        end
        if renderContext and not peek(renderContext.Active) then
            return
        end
        props.OnPurchase(peek(productStates.Asset), peek(productStates.ProductId))
    end
    local function onGift()
        if not peek(productStates.IsPolicyEligible) then
            return
        end
        if renderContext and not peek(renderContext.Active) then
            return
        end
        props.OnGift(peek(productStates.Asset), peek(productStates.GiftProductId))
    end
    local function onPreview()
        if renderContext and not peek(renderContext.Active) then
            return
        end
        props.OnPreview(peek(productStates.Asset), peek(productStates.ProductId))
    end

    return button:set(scope:ButtonBase(Utils.merge(props, {
        [OnEvent("Activated")] = onPurchase,

        Content = {
            scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),

                Content = {
                    props.Content,

                    scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,

                        Content = {
                            scope:Block({
                                Size = UDim2.fromScale(0, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Padding = UDim.new(0, 12),

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 16),
                                        PaddingBottom = UDim.new(0, 12)
                                    },
                                    Text = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        VerticalAlignment = Enum.VerticalAlignment.Top,
                                        Padding = UDim.new(0, -2),

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            Name = scope:GlowTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = productStates.Name,
                                                TextGradient = productStates.AssetGradient,
                                                GradientRotation = 90,
                                                TextSize = 32
                                            }),
                                            Description = scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = productStates.Description,
                                                TextSize = 18,
                                                TextTransparency = 0.25,
                                                TextWrapped = true,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                LayoutOrder = 10
                                            })
                                        }
                                    }),
                                    Slots = scope:BlackVirtualScroller({
                                        ScrollingFrame = rewardScrollingFrame,
                                        Rewards = productStates.Rewards,
                                        ItemHeight = scope:Lerp(0, 64, contentScale),
                                        SlotSize = scope:Lerp(0, 72, contentScale),
                                        ItemPadding = 4,
                                        ScrollBarImageColor3 = scope:KeyOf(
                                            productStates.AssetGradient,
                                            "Keypoints",
                                            1,
                                            "Value"
                                        ),
                                        ScrollBarThickness = 4,
                                        HorizontalPadding = UDim.new(0, 8),
                                        VerticalPadding = UDim.new(0, 6),
                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                        ScrollingFrameConstructor = Components.RewardScroller,
                                        PaddingTop = UDim.new(0, 8),
                                        PaddingLeft = UDim.new(0, 8),
                                        PaddingRight = UDim.new(0, 8),
                                        PaddingBottom = UDim.new(0, 8),
                                        BypassesLimit = true,
                                        LayoutOrder = 50
                                    })
                                }
                            }),
                            FeaturedReward = scope:Computed(function(use, scope: typeof(scope))
                                if use(isDisplayEnabled) then
                                    return scope:StyledBlock({
                                        Size = scope:Lerp(
                                            UDim2.fromScale(0.4, 1),
                                            UDim2.new(0.4, 20, 1, 0),
                                            buttonStates.Spring
                                        ),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        LayoutOrder = 10,
                                        ZIndex = -10,

                                        Styling = {
                                            scope:AssetIcon({
                                                Size = UDim2.fromScale(1, 1),
                                                Position = UDim2.fromScale(0.3, 0.5),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                Asset = scope:KeyOf(featuredReward, "Asset"),
                                                Data = scope:KeyOf(featuredReward, "Data"),
                                                -- Amount = scope:KeyOf(featuredReward,
                                                -- "Amount"),
                                                CameraDistance = scope:Lerp(8.5, 8, buttonStates.Spring),
                                                CameraRotation = 0.5,
                                                CameraOffset = scope:Lerp(
                                                    Vector3.new(0, 1, 0),
                                                    Vector3.new(0, 0.9, 0),
                                                    buttonStates.Spring
                                                ),
                                                TextSize = 48,

                                                [Children] = {
                                                    [Children] = scope:New "UIAspectRatioConstraint" {},

                                                    scope:Shine({
                                                        Size = scope:Lerp(
                                                            UDim2.fromScale(2, 2),
                                                            UDim2.fromScale(2.5, 2.5),
                                                            buttonStates.Spring
                                                        ),
                                                        Position = UDim2.fromScale(0.5, 0.5),
                                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                                        Gradient = scope:Output(
                                                            Utils.overlay,
                                                            productStates.AssetGradient
                                                        ),
                                                        Transparency = 0,
                                                        GradientRotation = 90,
                                                        StaticGradient = true,
                                                        TransparencyGradient = NumberSequence.new({
                                                            NumberSequenceKeypoint.new(0, 0),
                                                            NumberSequenceKeypoint.new(0.8, 1),
                                                            NumberSequenceKeypoint.new(1, 1)
                                                        }),
                                                        ZIndex = -100
                                                    })
                                                }
                                            })
                                        }
                                    })
                                end
                            end)
                        },
                        Styling = {
                            BackgroundRewards = scope:Block({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                ClipsDescendants = true,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    },
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 24),
                                        PaddingRight = UDim.new(0, 24),
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12)
                                    },
                                    scope:ForPairs(
                                        productStates.BackgroundRewards,
                                        function(use, scope: typeof(scope), index: number, reward: string)
                                            local random = Random.new(index + 5)
                                            local yPos = random:NextNumber(0, 0.8)
                                            local size = random:NextNumber(1.4, 2)

                                            return index,
                                                scope:New "Frame" {
                                                    Size = UDim2.fromScale(1, 0.75),
                                                    BackgroundTransparency = 1,
                                                    LayoutOrder = index,

                                                    [Children] = {
                                                        scope:New "UIAspectRatioConstraint" {
                                                            AspectRatio = scope:Lerp(1, 1.25, buttonStates.Spring)
                                                        },
                                                        scope:New "UISizeConstraint" {
                                                            MaxSize = Vector2.new(math.huge, 96)
                                                        },
                                                        scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Fill
                                                        },

                                                        scope:AssetIcon({
                                                            Size = UDim2.fromScale(size, size),
                                                            Position = UDim2.fromScale(0.5, yPos),
                                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                                            Asset = reward,
                                                            HideText = true
                                                        })
                                                    }
                                                }
                                        end
                                    )
                                }
                            }),
                            scope:RoundFrame({
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = 0.25,
                                CornerRadius = props.CornerRadius,
                                CornerPosition = Vector2.new(0.5, 0),
                                ZIndex = 10,

                                [Children] = {
                                    Gradient = scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundTransparency = 0.25,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = props.CornerRadius
                                            },
                                            scope:New "UIGradient" {
                                                Color = productStates.AssetGradient,
                                                Transparency = NumberSequence.new(1, 0),
                                                Rotation = 90
                                            }
                                        }
                                    },
                                    scope:Checkered({
                                        Size = UDim2.fromScale(1, 1),
                                        ImageColor3 = Colors.Black,
                                        ImageTransparency = 0.9,
                                        ZIndex = 10,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = props.CornerRadius
                                            }
                                        }
                                    })
                                }
                            }),
                            LeftShine = scope:New "Frame" {
                                Size = UDim2.new(0.5, 0, 0, 160),
                                Position = UDim2.fromScale(0, 1),
                                AnchorPoint = Vector2.new(0, 1),
                                BackgroundTransparency = scope:Lerp(0.75, 0.5, buttonStates.Spring),
                                ZIndex = 25,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    },
                                    scope:New "UIGradient" {
                                        Color = productStates.AssetGradient,
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 1),
                                            NumberSequenceKeypoint.new(0.5, 1),
                                            NumberSequenceKeypoint.new(0.501, 0.8),
                                            NumberSequenceKeypoint.new(1, 1)
                                        }),
                                        Rotation = 110
                                    }
                                }
                            },
                            RightShine = scope:New "Frame" {
                                Size = UDim2.new(0.5, 0, 0, 160),
                                Position = UDim2.fromScale(1, 1),
                                AnchorPoint = Vector2.new(1, 1),
                                BackgroundTransparency = scope:Lerp(0.75, 0.5, buttonStates.Spring),
                                ZIndex = 25,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    },
                                    scope:New "UIGradient" {
                                        Color = productStates.AssetGradient,
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 1),
                                            NumberSequenceKeypoint.new(0.5, 1),
                                            NumberSequenceKeypoint.new(0.501, 0.8),
                                            NumberSequenceKeypoint.new(1, 1)
                                        }),
                                        Rotation = 70
                                    }
                                }
                            },
                            Hover = scope:Computed(function(use, scope: typeof(scope))
                                if use(buttonStates.Hovering) then
                                    return scope:RoundFrame({
                                        BackgroundColor3 = Colors.Black,
                                        BackgroundTransparency = scope:Lerp(1, 0.5, buttonStates.Spring),
                                        CornerRadius = props.CornerRadius,
                                        CornerPosition = Vector2.new(0.5, 0),
                                        ZIndex = 30
                                    })
                                end
                            end),
                            Decals = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.DisplayDecals) then
                                    return {
                                        Right = scope:ProductDecal({
                                            Size = scope:Lerp(
                                                UDim2.new(0, 240, 1, 0),
                                                UDim2.new(0, 280, 1.2, 0),
                                                buttonStates.Spring
                                            ),
                                            ProductStates = productStates,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                            ZIndex = 40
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
                    }),
                    Footer = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            scope:PrimaryButton({
                                Size = UDim2.fromOffset(56, 56),
                                Icon = Images.Icons_26px.Eye,
                                Gradient = Colors.Gradients.Grey,

                                [Keys.Tooltip] = "Preview Contents",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                [OnEvent("Activated")] = onPreview
                            }),
                            scope:New "Frame" {
                                Size = UDim2.new(),
                                BackgroundTransparency = 1,
                                LayoutOrder = 50,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            },
                            scope:PrimaryButton({
                                Size = UDim2.fromOffset(56, 56),
                                Icon = Images.Icons_26px.Gift,
                                Disabled = scope:Not(productStates.IsPolicyEligible),
                                Gradient = Colors.Gradients.Purple,
                                LayoutOrder = 90,

                                [Keys.Tooltip] = "Gift Player",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                [OnEvent("Activated")] = onGift
                            }),
                            scope:BuyButton({
                                Size = UDim2.fromOffset(240, 56),
                                Price = productStates.Price,
                                Currency = "Robux",
                                TextSize = 22,
                                Disabled = scope:Or(
                                    scope:Not(productStates.IsPurchasable),
                                    scope:Not(productStates.IsPolicyEligible)
                                ),
                                LayoutOrder = 100,

                                [OnEvent("Activated")] = onPurchase

                                -- soulless would like to remove the raw value/ original
                                -- price labels Overlay = { OriginalPrice =
                                -- scope:Computed(function(use, scope: typeof(scope)) if
                                -- not use(hasOriginalPrice) then return end
                                --
                                --      return scope:StyledTextLabel {
                                --          AutomaticSize = Enum.AutomaticSize.XY,
                                --          Position = UDim2.new(1, -8, 0, 0),
                                --          AnchorPoint = Vector2.new(1, 0.5),
                                --          Text = scope:Computed(function(use)
                                --              local originalPrice = use(productStates.OriginalPrice) or 0
                                --              local formattedPrice = Utils.formatNumber(originalPrice)
                                --              return `{formattedPrice}{Constants.Robux}`
                                --          end),
                                --          TextSize = 22,
                                --          TextTransparency = 0.25,
                                --
                                --          [Children] = scope:Sizeless {
                                --              [Children] = scope:Frame {
                                --                  Size = UDim2.new(1, 16, 0, 2),
                                --                  Position = UDim2.fromScale(0.5, 0.5),
                                --                  AnchorPoint = Vector2.new(0.5, 0.5),
                                --                  Rotation = 5,
                                --                  BackgroundColor3 = Colors.DeepRed,
                                --                  BackgroundTransparency = 0,
                                --              }
                                --          },
                                --      }
                                --  end), },
                            })
                        },
                        Styling = scope:RoundFrame({
                            BackgroundColor3 = Colors.DarkerGray,
                            CornerRadius = props.CornerRadius,
                            CornerPosition = Vector2.new(0.5, 1)
                        })
                    })
                },
                Styling = {
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            }
                        }
                    },
                    Glow = scope:BorderGlow({
                        Size = UDim2.new(1, 64, 1, 64),
                        ImageTransparency = 0.75,
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Color = productStates.AssetGradient,
                            Rotation = 90
                        }
                    })
                },
                Overlay = {
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Position = UDim2.new(1, -12, 0, 12),
                        AnchorPoint = Vector2.xAxis,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        Padding = UDim.new(0, 8),
                        ZIndex = 100,

                        [Children] = {
                            Timer = scope:Computed(function(use, scope: typeof(scope))
                                if not use(timerStates.IsActive) then
                                    return
                                end

                                return scope:StyledIconLabel({
                                    Icon = Images.Icons_26px.Clock,
                                    Text = scope:Computed(function(use)
                                        local timeLeft = use(timerStates.TimeLeft) or 0
                                        local formattedTime = Utils.formatTime(timeLeft, 2, "Short")
                                        return `Gone in {formattedTime}!`
                                    end),
                                    StyledBlockConstructor = Components.ThemedBlock,
                                    Theme = "Outlined",
                                    Gradient = Colors.Gradients.BrightRed,
                                    BackgroundTransparency = 0,
                                    LayoutOrder = 100,

                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundTransparency = 0.25,
                                            ZIndex = 1000,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(1, 0)
                                                },
                                                scope:GradientShine({
                                                    Color = Colors.Gradients.BrightRed,
                                                    Speed = 0.5,
                                                    Interval = 1,
                                                    Rotation = 0
                                                })
                                            }
                                        }
                                    }
                                })
                            end),
                            PurchaseLimit = scope:Computed(function(use, scope: typeof(scope))
                                if use(productStates.HasPurchaseLimit) then
                                    return scope:StyledIconLabel({
                                        Text = scope:Output(string.format, "%ix Left", productStates.PurchasesLeft),
                                        StyledBlockConstructor = Components.ThemedBlock,
                                        Theme = "Outlined",
                                        Gradient = productStates.AssetGradient
                                    })
                                end
                            end),
                            PolicyRestricted = scope:Computed(function(use, scope: typeof(scope))
                                if not use(productStates.IsPolicyEligible) then
                                    return scope:DarkTag({
                                        Text = productStates.PolicyLabel,
                                        [Keys.Tooltip] = productStates.PolicyMessage,
                                        TextTransparency = 0.25,
                                        Gradient = productStates.AssetGradient,
                                        VerticalPadding = UDim.new(0, 4),
                                        LayoutOrder = 10
                                    })
                                end
                            end),

                            FeaturedDiscount = scope:Computed(function(use, scope: typeof(scope))
                                if not use(showPriceValue) or not use(hasOriginalPrice) then
                                    return
                                end

                                local brightGradient = scope:Output(Utils.overlay, productStates.AssetGradient)
                                local spring = scope:Spring(scope:Value(0), 12)

                                table.insert(
                                    scope,
                                    task.spawn(function()
                                        while true do
                                            task.wait(2)
                                            spring:addVelocity(5)
                                        end
                                    end)
                                )

                                return scope:Frame({
                                    Size = UDim2.fromOffset(60, 60),
                                    LayoutOrder = 1000,

                                    [Children] = scope:Frame({
                                        Size = UDim2.fromScale(80 / 60, 80 / 60),
                                        Position = UDim2.fromScale(1, 0),
                                        AnchorPoint = Vector2.new(0.75, 0.25),

                                        [Children] = scope:Image({
                                            Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.fromScale(2, 2), spring),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Rotation = scope:Lerp(0, 15, spring),
                                            Image = "rbxassetid://96485089044870",
                                            ImageGradient = productStates.AssetGradient,
                                            GradientRotation = 90,

                                            [Children] = {
                                                scope:Image({
                                                    Size = UDim2.fromScale(1, 1),
                                                    Image = "rbxassetid://96485089044870",
                                                    ImageGradient = productStates.AssetGradient,
                                                    GradientRotation = 90,

                                                    [Children] = scope:GradientShine({
                                                        Color = brightGradient,
                                                        Speed = 0.5,
                                                        Interval = 1,
                                                        Rotation = 45
                                                    })
                                                }),
                                                scope:Block({
                                                    Size = UDim2.fromScale(1, 1),
                                                    Rotation = 5,
                                                    AutomaticSize = Enum.AutomaticSize.None,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                                    ZIndex = 10,

                                                    [Children] = {
                                                        scope:StyledTextLabel({
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            Text = scope:Computed(function(use)
                                                                local price = use(productStates.Price) or 1
                                                                local originalPrice = use(productStates.OriginalPrice)
                                                                    or 1
                                                                local multiplier = originalPrice / price
                                                                local decimalsDisplayed = if multiplier >= 10
                                                                    then 0
                                                                    else 1
                                                                local displayedMultiplier =
                                                                    Utils.roundNumber(multiplier, decimalsDisplayed)
                                                                return `{displayedMultiplier}x`
                                                            end),
                                                            TextSize = 28
                                                        }),
                                                        scope:StyledTextLabel({
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            Text = "Value",
                                                            TextSize = 18,
                                                            TextGradient = brightGradient,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.Heavy
                                                            ),
                                                            LayoutOrder = 10
                                                        })
                                                    }
                                                })
                                            }
                                        })
                                    })
                                })
                            end)
                        }
                    }),

                    Tag = scope:Computed(function(use, scope: typeof(scope))
                        if use(productStates.HasTag) then
                            return scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Position = UDim2.new(0, 16, 0, 0),
                                AnchorPoint = Vector2.new(0, 0.5),
                                Text = productStates.Tag,
                                TextGradient = scope:ScrollingGradient({
                                    ColorSequence = scope:Output(
                                        Utils.overlay,
                                        productStates.AssetGradient,
                                        Colors.White,
                                        0.5
                                    )
                                }),
                                GradientRotation = 0,
                                TextSize = 22,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                ZIndex = 100
                            })
                        end
                    end),
                    Shine = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Shining) then
                            return {
                                GradientShine = scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 0.75,
                                    ZIndex = 10,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = props.CornerRadius
                                        },
                                        scope:GradientShine({
                                            Color = productStates.AssetGradient,
                                            Speed = 0.5,
                                            Interval = 2,
                                            Rotation = 45
                                        })
                                    }
                                },
                                ShineStroke = scope:Stroke({
                                    Thickness = 2,
                                    Inset = 2,
                                    Color = Colors.White,
                                    Transparency = 0.25,
                                    CornerRadius = props.CornerRadius,

                                    [Children] = scope:GradientShine({
                                        Color = productStates.AssetGradient,
                                        Speed = 0.5,
                                        Interval = 2,
                                        Rotation = 45
                                    })
                                })
                            }
                        end
                    end),
                    InnerStroke = scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.White,
                        Transparency = scope:Lerp(0.75, 0.5, buttonStates.HoverSpring),
                        CornerRadius = props.CornerRadius,

                        [Children] = scope:New "UIGradient" {
                            Color = productStates.AssetGradient,
                            Rotation = -90
                        }
                    }),
                    InnerStroke2 = scope:Stroke({
                        Thickness = 4,
                        Inset = 6,
                        Color = Colors.White,
                        Transparency = scope:Lerp(0.95, 0.9, buttonStates.HoverSpring),
                        CornerRadius = props.CornerRadius,

                        [Children] = scope:New "UIGradient" {
                            Color = scope:Output(Utils.overlay, productStates.AssetGradient),
                            Rotation = -90
                        }
                    }),
                    scope:Stroke({
                        Thickness = 3,
                        Inset = 0,
                        Color = Colors.Black,
                        Transparency = 0,
                        CornerRadius = props.CornerRadius
                    }),
                    scope:HoverStroke({
                        Hovering = buttonStates.Hovering,
                        CornerRadius = props.CornerRadius
                    })
                }
            })
        }
    })))
end
