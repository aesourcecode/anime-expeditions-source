local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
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
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ButtonBase = require(Package.Components.Base.Button),
    CheckBox = require(Package.Components.Base.Button.CheckBox),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    DarkTag = require(Package.Components.Labels.DarkTag),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    Checkered = require(Package.Components.Patterns.Checkered),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Shine = require(Package.Components.Effects.Shine),
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    ProductTimerProcessor = require(Package.Components.Processors.Asset.ProductTimer),
    ProductDecal = require(Package.Components.Menu.Store.ProductDecal),
    LuckOddsButton = require("@game/ReplicatedStorage/FusionPackage/Components/Prompts/LuckOddsButton")
}

type Properties = ButtonBase.Properties & {
    ProductStates: ProductProcessor.State?,
    ProductId: Fusion.UsedAs<number>,
    Shining: Fusion.UsedAs<boolean>?,
    DisplayDecals: Fusion.UsedAs<boolean>?,

    ContentScale: Fusion.UsedAs<number>?,
    OnGift: (product: string, productId: number) -> (),
    OnPreview: (product: string, productId: number) -> (),
    OnPurchase: (product: string, productId: number) -> ()
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 330),
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    CornerRadius = UDim.new(0, 8),
    DisableScaling = true,

    OnPurchase = Actions.StorePurchaseProduct,
    OnGift = Actions.StoreGiftProduct
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local renderContext = RenderContext.get(scope)

    -- States
    local productStates = props.ProductStates or scope:ProductProcessor(props)
    local timerStates = scope:ProductTimerProcessor({ AssetStates = productStates })

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, 25)
    local contentScale = props.ContentScale or 1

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
                                LayoutOrder = 10,
                                ZIndex = 5,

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
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        VerticalAlignment = Enum.VerticalAlignment.Top,
                                        Padding = UDim.new(0, -2),

                                        [Children] = {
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
                                    scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = props.HorizontalAlignment,
                                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            scope:ForPairs(productStates.Rewards, function(
                                                use,
                                                scope: typeof(scope),
                                                index: number,
                                                rewardEntry
                                            )
                                                local hasBonus = scope:IsValid(rewardEntry.Bonus)
                                                local bonusAmount = rewardEntry.Bonus or 0

                                                return index,
                                                    scope:Block({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        FillDirection = Enum.FillDirection.Horizontal,
                                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                                        LayoutOrder = index,

                                                        [Children] = {
                                                            Base = scope:AssetIcon({
                                                                Size = scope:Lerp(
                                                                    UDim2.new(),
                                                                    UDim2.fromOffset(96, 96),
                                                                    contentScale
                                                                ),
                                                                Asset = rewardEntry.Asset,
                                                                Amount = rewardEntry.Amount - bonusAmount,
                                                                TextGradient = scope:Output(
                                                                    Utils.overlay,
                                                                    productStates.AssetGradient
                                                                ),
                                                                Shining = props.Shining
                                                                -- HasTooltip = true,
                                                            }),
                                                            Bonus = scope:Computed(function(use, scope: typeof(scope))
                                                                if use(hasBonus) then
                                                                    return {
                                                                        Arrow = scope:Icon_26px({
                                                                            Size = UDim2.fromOffset(36, 36),
                                                                            Icon = Images.Icons_26px.Add,
                                                                            LayoutOrder = 5
                                                                        }),
                                                                        scope:AssetIcon({
                                                                            Size = scope:Lerp(
                                                                                UDim2.new(),
                                                                                UDim2.fromOffset(96, 96),
                                                                                contentScale
                                                                            ),
                                                                            Asset = rewardEntry.Asset,
                                                                            Amount = bonusAmount,
                                                                            SubText = "Bonus",
                                                                            TextGradient = scope:ScrollingGradient({
                                                                                ColorSequence = productStates.AssetGradient
                                                                            }),
                                                                            GradientRotation = 0,
                                                                            Shining = props.Shining,
                                                                            -- HasTooltip =
                                                                            -- true,
                                                                            LayoutOrder = 10
                                                                        })
                                                                    }
                                                                end
                                                            end)
                                                        }
                                                    })
                                            end),

                                            FallbackIcon = scope:Computed(function(use, scope: typeof(scope))
                                                local rewards = use(productStates.Rewards)
                                                if rewards and next(rewards) then
                                                    return
                                                end

                                                return scope:AssetIcon({
                                                    Size = scope:Lerp(
                                                        UDim2.new(),
                                                        UDim2.fromOffset(96, 96),
                                                        contentScale
                                                    ),
                                                    AssetStates = productStates,
                                                    Shining = props.Shining
                                                })
                                            end)
                                        }
                                    })
                                }
                            })
                        },
                        Styling = {
                            BackgroundRewards = scope:Block({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                HorizontalAlignment = Enum.HorizontalAlignment.Right,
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
                                                    Size = UDim2.fromScale(1, 0.85),
                                                    BackgroundTransparency = 1,
                                                    LayoutOrder = index,

                                                    [Children] = {
                                                        scope:New "UIAspectRatioConstraint" {
                                                            AspectRatio = scope:Lerp(1, 1.25, buttonStates.Spring)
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
                                        Left = scope:ProductDecal({
                                            Size = scope:Lerp(
                                                UDim2.new(0, 240, 1, 0),
                                                UDim2.new(0, 280, 1.2, 0),
                                                buttonStates.Spring
                                            ),
                                            ProductStates = productStates,
                                            ZIndex = 40
                                        }),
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
                            InfoButton = scope:Computed(function(use, scope: typeof(scope))
                                return scope:LuckOddsButton({
                                    Product = use(productStates.Asset),
                                    Size = UDim2.fromOffset(56, 56),
                                    LayoutOrder = 80,

                                    [Keys.TooltipPosition] = Vector2.new(0.5, 0)
                                })
                            end),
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

                                Disabled = scope:Not(productStates.IsPolicyEligible),

                                TextSize = 22,
                                LayoutOrder = 100,

                                [OnEvent("Activated")] = onPurchase,

                                [Children] = {
                                    PurchaseLimit = scope:Computed(function(use, scope: typeof(scope))
                                        if use(productStates.HasPurchaseLimit) then
                                            return scope:DarkTag({
                                                Position = UDim2.new(1, 8, 0, 0),
                                                AnchorPoint = Vector2.new(1, 0.5),
                                                Text = scope:Output(
                                                    string.format,
                                                    "Purchase Limit: %i",
                                                    productStates.PurchaseLimit
                                                ),
                                                TextTransparency = 0.25,
                                                Gradient = productStates.AssetGradient,
                                                VerticalPadding = UDim.new(0, 4),
                                                ZIndex = 100
                                            })
                                        end
                                    end),

                                    PolicyRestricted = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(productStates.IsPolicyEligible) then
                                            return scope:DarkTag({
                                                Position = UDim2.new(1, 8, 0, 0),
                                                AnchorPoint = Vector2.new(1, 0.5),
                                                Text = productStates.PolicyLabel,
                                                [Keys.Tooltip] = productStates.PolicyMessage,
                                                TextTransparency = 0.25,
                                                Gradient = productStates.AssetGradient,
                                                VerticalPadding = UDim.new(0, 4),
                                                ZIndex = 100
                                            })
                                        end
                                    end)
                                }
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
                    Timer = scope:Computed(function(use, scope: typeof(scope))
                        if not use(timerStates.IsActive) then
                            return
                        end

                        return scope:StyledIconLabel({
                            Position = UDim2.new(1, -16, 0, 0),
                            AnchorPoint = Vector2.new(1, 0.5),
                            Icon = Images.Icons_26px.Clock,
                            Text = scope:Computed(function(use)
                                local timeLeft = use(timerStates.TimeLeft) or 0
                                local formattedTime = Utils.formatTime(timeLeft, 1, "Short")
                                return `{formattedTime} Left!`
                            end),
                            StyledBlockConstructor = Components.ThemedBlock,
                            Theme = "Outlined",
                            Gradient = Colors.Gradients.BrightRed,
                            BackgroundTransparency = 0,
                            ZIndex = 100,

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
