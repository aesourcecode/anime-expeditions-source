local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UI = require(script.Parent.Parent.UI)

local Children = Fusion.Children
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    ShopItem = require(Package.Components.Shop.ShopItem),
    ShopItemProcessor = require(Package.Components.Processors.ShopItem),
    CurrencyLabel = require(Package.Components.HUD.BottomHUD.CurrencyLabel)
}

export type Properties = {
    Data: any,
    Gradient: Fusion.UsedAs<ColorSequence>,
    UIScale: Fusion.UsedAs<number>?,
    Preview: boolean?,
    Request: (name: string, callback: (() -> ())?) -> (),
    [any]: any
}

return function(parentScope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(parentScope, Fusion, State, UI, Components)
    local data = props.Data
    local shop = data.ShopStates
    local hasItems = scope:Computed(function(use)
        return next(use(shop.Items) or {}) ~= nil
    end)

    return scope:New "Frame" {
        Name = "Exchange",
        Size = UDim2.fromOffset(1280, 700),
        BackgroundTransparency = 1,

        [Children] = {
            Shopkeeper = scope:StageUnit({
                Asset = data.Shopkeeper,
                Position = UDim2.fromOffset(204, 326),
                Size = UDim2.fromOffset(420, 580),
                UIScale = props.UIScale,
                Scale = 0.8,
                Distance = 5.8,
                Rotation = -0.18
            }),
            Merchant = scope:Tray({
                Name = "ShopkeeperLabel",
                Position = UDim2.fromOffset(32, 602),
                Size = UDim2.fromOffset(344, 86),
                Neutral = true,
                Content = scope:Identity({
                    Position = UDim2.fromOffset(16, 0),
                    Size = UDim2.fromOffset(312, 86),
                    Title = "Event Exchange",
                    Subtitle = "Trade your event earnings here.",
                    TitleSize = 28,
                    Gradient = props.Gradient
                })
            }),
            Shop = scope:Block({
                Position = UDim2.fromOffset(392, 18),
                Size = UDim2.fromOffset(856, 670),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 16),

                [Children] = {
                    Header = scope:Tray({
                        Name = "ExchangeHeader",
                        Size = UDim2.fromOffset(856, 88),
                        Neutral = true,
                        Content = {
                            Identity = scope:Identity({
                                Position = UDim2.fromOffset(16, 0),
                                Size = UDim2.fromOffset(488, 88),
                                Title = "Event Shop",
                                Subtitle = "Limited event offers",
                                TitleSize = 30,
                                Gradient = props.Gradient
                            }),
                            Balance = scope:CurrencyLabel({
                                Position = UDim2.fromOffset(544, 16),
                                Size = UDim2.fromOffset(296, 56),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Currency = data.Currency,
                                Amount = data.CurrencyAmount,
                                TextSize = 28,
                                TextGradient = Colors.Gradients.White,
                                IconSize = UDim2.fromOffset(44, 44)
                            })
                        }
                    }),
                    Stock = scope:Tray({
                        Name = "ExchangeStock",
                        Size = UDim2.fromOffset(856, 566),
                        LayoutOrder = 10,
                        Neutral = true,
                        Content = scope:Computed(function(use, childScope)
                            if not use(hasItems) then
                                return UI.Identity(childScope, {
                                    Position = UDim2.fromOffset(24, 24),
                                    Size = UDim2.new(1, -48, 0, 0),
                                    TopAligned = true,
                                    Title = "Exchange Stock Unavailable",
                                    Subtitle = "The event shop has not supplied any offers yet.",
                                    TitleSize = 28
                                })
                            end

                            return childScope:New "ScrollingFrame" {
                                Name = "NativeShopItems",
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                CanvasSize = UDim2.new(),
                                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                                ScrollingDirection = Enum.ScrollingDirection.Y,
                                ScrollBarThickness = 8,
                                ScrollBarImageColor3 = childScope:KeyOf(props.Gradient, "Keypoints", 1, "Value"),

                                [Children] = {
                                    childScope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 16),
                                        PaddingBottom = UDim.new(0, 16),
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 24)
                                    },
                                    childScope:New "UIGridLayout" {
                                        CellSize = UDim2.fromOffset(250, 320),
                                        CellPadding = UDim2.fromOffset(16, 16),
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        SortOrder = Enum.SortOrder.LayoutOrder
                                    },
                                    childScope:ForPairs(shop.Items, function(use, itemScope, index, record)
                                        local itemStates = Components.ShopItemProcessor(itemScope, {
                                            ShopStates = shop,
                                            Info = record
                                        })
                                        if props.Preview then
                                            -- Native offers and limits, with a local
                                            -- review wallet and empty inventory.
                                            itemStates = table.clone(itemStates)
                                            itemStates.CurrencyAmount = data.CurrencyAmount
                                            itemStates.OwnedAmount = itemScope:Value(0)
                                            itemStates.HasSufficientCurrency = itemScope:Computed(function(use)
                                                return (use(data.CurrencyAmount) or 0) >= (use(itemStates.Price) or 0)
                                            end)
                                            itemStates.HasInsufficientSpace = itemScope:Computed(function(use)
                                                return (use(itemStates.InventoryLimit) or math.huge) <= 0
                                            end)
                                            itemStates.PurchasableAmount = itemScope:Computed(function(use)
                                                local maximum = use(itemStates.Stock) or math.huge
                                                local price = use(itemStates.Price) or 0
                                                if price > 0 then
                                                    maximum = math.min(
                                                        maximum,
                                                        math.floor((use(data.CurrencyAmount) or 0) / price)
                                                    )
                                                end
                                                local limit = use(itemStates.InventoryLimit) or math.huge
                                                local amount = use(itemStates.Amount) or 1
                                                return math.max(
                                                    0,
                                                    math.min(maximum, math.floor(limit / math.max(amount, 1)))
                                                )
                                            end)
                                            itemStates.Purchasable = itemScope:Computed(function(use)
                                                return use(itemStates.PurchasableAmount) > 0
                                            end)
                                        end
                                        return index,
                                            Components.ShopItem(itemScope, {
                                                Size = UDim2.fromOffset(250, 320),
                                                LayoutOrder = index,
                                                ItemStates = itemStates,
                                                OnPurchase = function(amount)
                                                    if not peek(itemStates.Purchasable) then
                                                        return false
                                                    end
                                                    if props.Preview then
                                                        props.Request("ShopPurchaseItem preview")
                                                        return false
                                                    end
                                                    return props.Request("ShopPurchaseItem", function()
                                                        return Actions.ShopPurchaseItem(
                                                            peek(shop.DataKey),
                                                            peek(shop.ShopKey),
                                                            index,
                                                            amount
                                                        )
                                                    end)
                                                end
                                            })
                                    end)
                                }
                            }
                        end)
                    })
                }
            })
        }
    }
end
