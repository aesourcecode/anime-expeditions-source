local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ShopItemProcessor = require(Package.Components.Processors.ShopItem)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    Burst = require(Package.Components.Effects.Burst),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    StarDecal = require(Package.Components.Decals.StarDecal),
    Checkered = require(Package.Components.Patterns.Checkered),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    AmountPrompt = require(Package.Components.Prompts.Amount),
    ShopPromptPurchase = require(Package.Components.Shop.ShopPromptPurchase)
}

type Properties = StyledBlock.Properties & {
    ItemStates: ShopItemProcessor.State,
    OnPurchase: (amount: number?) -> (),
    -- Extra children inside the item icon, so they follow its hover animation.
    IconContent: Fusion.Child?,
    -- Optional control beside the Buy button (e.g. forge auto-priority).
    BuyAccessory: Fusion.Child?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local itemStates: ShopItemProcessor.State = props.ItemStates

    -- Styling
    local gradient = itemStates.Gradient

    -- Functions
    local function onPromptPurchase()
        scope:ShopPromptPurchase({
            ItemStates = itemStates,
            ConfirmSinglePurchase = peek(itemStates.AlwaysConfirm),
            OnPurchase = props.OnPurchase
        })
    end

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 18),
                PaddingBottom = UDim.new(0, 8),
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8)
            },
            scope:Slot({
                Size = UDim2.fromOffset(120, 120),
                AssetStates = itemStates,
                Header = scope:Computed(function(use, scope: typeof(scope))
                    local stock = use(itemStates.Stock)
                    if math.isfinite(stock) then
                        if stock > 0 then
                            return `{Utils.formatNumber(stock)} Left!`
                        end
                        return `Out of Stock`
                    end
                end),
                PreviewRange = scope:Computed(function(use)
                    local data = use(itemStates.Data) or {}
                    local assetStats = data.Stats or {}
                    return next(assetStats) == nil
                end),
                Disabled = scope:Not(itemStates.Purchasable),
                DisplayType = "Textless",
                Content = props.IconContent
            }),
            scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 4),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local displayName = use(itemStates.DisplayName)
                            local amount = use(itemStates.Amount) or 1

                            if amount > 1 then
                                return `{Utils.formatNumber(amount)}x {displayName}`
                            end
                            return displayName
                        end),
                        TextSize = 28,
                        TextGradient = scope:ScrollingGradient({
                            ColorSequence = gradient
                        }),
                        TextTransparency = scope:Switch(itemStates.OutOfStock)({
                            [false] = 0,
                            [true] = 0.5
                        }),
                        GradientRotation = 0,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Center
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Text = itemStates.Description,
                        TextSize = 18,
                        TextWrapped = true,
                        TextTransparency = 0.5,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = Enum.TextXAlignment.Center,
                        TextYAlignment = Enum.TextYAlignment.Top,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        LayoutOrder = 10,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            }),
            scope:Block({
                Size = UDim2.new(1, 0, 0, 56),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),
                LayoutOrder = 50,

                [Children] = {
                    scope:BuyButton({
                        Size = UDim2.fromScale(0, 1),
                        TotalPrice = itemStates.Price,
                        Discount = itemStates.DiscountPercentage,
                        Currency = itemStates.Currency,
                        CurrencyAmount = itemStates.CurrencyAmount,
                        BuyAmount = itemStates.Amount,
                        Disabled = scope:Not(itemStates.Purchasable),
                        Text = scope:Switch(itemStates.HasInsufficientSpace)({
                            [true] = "Max Inventory"
                        }),
                        TextSize = 22,
                        Alignment = "Center",

                        [OnEvent("Activated")] = onPromptPurchase,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    props.BuyAccessory
                }
            })
        },
        Styling = {
            props.Styling,

            Fill = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    Gradient = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.White,
                        BackgroundTransparency = scope:Switch(itemStates.OutOfStock)({
                            [false] = 0.65,
                            [true] = 0.85
                        }),
                        ZIndex = 10,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(1, 0),
                                Color = gradient,
                                Rotation = 90
                            }
                        }
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.White,
                        Transparency = scope:Switch(itemStates.OutOfStock)({
                            [false] = 0.65,
                            [true] = 0.85
                        }),
                        CornerRadius = props.CornerRadius,
                        ZIndex = 20,

                        [Children] = scope:New "UIGradient" {
                            Color = gradient,
                            Rotation = 90
                        }
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        CornerRadius = props.CornerRadius,
                        ZIndex = 20
                    }),
                    scope:SoftGlow({
                        Size = UDim2.fromScale(1.5, 1.5),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        ImageColor3 = Colors.Black,
                        ZIndex = 15
                    }),
                    scope:StarDecal({
                        Size = UDim2.new(1, -4, 1, -4),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        ImageTransparency = 0.85,
                        ImageGradient = gradient,
                        GradientTransparency = NumberSequence.new(0, 1),
                        GradientRotation = 90,
                        ZIndex = 10,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }),
                    scope:Checkered({
                        Size = UDim2.new(1, -4, 1, -4),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        ImageTransparency = 0.75,
                        ZIndex = 15,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }),
                    LeftShine = scope:New "Frame" {
                        Size = UDim2.new(0.5, 0, 1, 0),
                        Position = UDim2.fromScale(0, 1),
                        AnchorPoint = Vector2.new(0, 1),
                        ZIndex = 5,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 1),
                                    NumberSequenceKeypoint.new(0.5, 1),
                                    NumberSequenceKeypoint.new(0.501, 1),
                                    NumberSequenceKeypoint.new(1, 0.8)
                                }),
                                Rotation = 155
                            }
                        }
                    },
                    RightShine = scope:New "Frame" {
                        Size = UDim2.new(0.5, 0, 1, 0),
                        Position = UDim2.fromScale(1, 1),
                        AnchorPoint = Vector2.new(1, 1),
                        ZIndex = 5,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 1),
                                    NumberSequenceKeypoint.new(0.5, 1),
                                    NumberSequenceKeypoint.new(0.501, 1),
                                    NumberSequenceKeypoint.new(1, 0.8)
                                }),
                                Rotation = 25
                            }
                        }
                    }
                }
            }
        }
    }))
end
