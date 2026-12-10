local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local ShopItemProcessor = require(Package.Components.Processors.ShopItem)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Frame = require(Package.Components.Base.Frame),
    ButtonBase = require(Package.Components.Base.Button),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    Burst = require(Package.Components.Effects.Burst),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Noise = require(Package.Components.Patterns.Noise),
    Checkered = require(Package.Components.Patterns.Checkered),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    AmountPrompt = require(Package.Components.Prompts.Amount)
}

type Properties = StyledBlock.Properties & ButtonBase.Properties & {
    ItemStates: ShopItemProcessor.State,
    BuyAmount: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 4),
    BuyAmount = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local itemStates: ShopItemProcessor.State = props.ItemStates

    -- States
    local playerBalance = scope:KeyOf(Dependencies.GamePlayerState, "Yen")
    local hasInsufficientBalance = scope:Computed(function(use, scope: typeof(scope))
        local playerBalance = use(playerBalance) or 0
        local buyAmount = use(props.BuyAmount) or 1
        local price = use(itemStates.Price) or 0
        local totalPrice = price * buyAmount
        return playerBalance < totalPrice
    end)
    local priceText = scope:Computed(function(use, scope: typeof(scope))
        local price = use(itemStates.Price) or 0
        local buyAmount = use(props.BuyAmount) or 1
        local totalPrice = price * buyAmount
        local formattedPrice = Utils.formatNumber(totalPrice)
        return `{Constants.Yen}{formattedPrice}`
    end)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local size = scope:Lerp(UDim2.fromOffset(160, 160), UDim2.fromOffset(180, 180), buttonStates.Spring)

    return scope:StyledBlock(Utils.merge(props, {
        Styling = {
            button:set(scope:ButtonBase(Utils.merge(props, {
                Size = size,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Interactable = itemStates.Purchasable
            })))
        },
        Overlay = {
            scope:AssetIcon({
                Size = size,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AssetStates = itemStates,
                Disabled = itemStates.OutOfStock,
                TextSize = 36,
                HasTooltip = true,

                Inputs = scope:Computed(function(use)
                    if use(itemStates.Purchasable) then
                        return {
                            MouseLeftButton = {
                                Text = "Purchase Item",
                                TagText = priceText
                            }
                        }
                    end
                end),

                [Keys.TooltipPosition] = Vector2.new(1, 0.5),

                [Children] = {
                    OutOfStock = scope:Computed(function(use, scope: typeof(scope))
                        if use(itemStates.OutOfStock) then
                            return scope:StyledBlock({
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 8),
                                ZIndex = 100,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12),
                                        PaddingTop = UDim.new(0, 6),
                                        PaddingBottom = UDim.new(0, 6)
                                    },
                                    Text = scope:ShadowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Sold Out",
                                        TextSize = 28,
                                        TextTransparency = 0,
                                        TextGradient = Colors.Gradients.InsufficientCash
                                    })
                                },
                                Styling = {
                                    scope:Frame({
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundColor3 = Colors.Black,
                                        BackgroundTransparency = 0.25,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = props.CornerRadius
                                            }
                                        }
                                    }),
                                    scope:Stroke({
                                        Thickness = 4,
                                        Inset = 4,
                                        Transparency = 0.5,
                                        CornerRadius = props.CornerRadius
                                    })
                                }
                            })
                        end
                    end)
                }
            }),
            scope:StyledBlock({
                Position = UDim2.fromScale(0.5, 1),
                AnchorPoint = Vector2.new(0.5, 1),
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),
                ZIndex = 100,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 6),
                        PaddingBottom = UDim.new(0, 6)
                    },
                    Text = scope:ShadowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = priceText,
                        TextSize = 24,
                        TextTransparency = 0,
                        TextGradient = scope:Switch(hasInsufficientBalance)({
                            Default = Colors.Gradients.YenText,
                            [true] = Colors.Gradients.InsufficientCash
                        })
                        -- FontFace = Font.fromName("Montserrat",
                        -- Enum.FontWeight.ExtraBold),
                    })
                },
                Styling = {
                    scope:Frame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.LightGray,
                        BackgroundTransparency = 0,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = props.Gradient,
                                Rotation = 90
                            }
                        }
                    }),
                    scope:Noise({
                        Size = UDim2.fromScale(1, 1),
                        ImageTransparency = 0.9
                    }),
                    scope:Stroke({
                        Thickness = 3,
                        Transparency = 0.5,
                        CornerRadius = props.CornerRadius
                    }),
                    scope:Stroke({
                        Thickness = 3,
                        Inset = 4,
                        Transparency = 0.75,
                        CornerRadius = props.CornerRadius
                    })
                }
            })
        }
    }))
end
