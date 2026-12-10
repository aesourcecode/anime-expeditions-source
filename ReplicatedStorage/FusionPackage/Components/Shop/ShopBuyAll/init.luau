local Package = script:FindFirstAncestor("FusionPackage")

local Cart = require(script.Cart)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Menu = require(Package.Components.Base.Menu),
    Block = require(Package.Components.Base.Block),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Row = require(script.Row)
}

export type Properties = {
    Entries: Fusion.UsedAs<{ Cart.Entry }>,
    ShopName: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    DeviceScale: Fusion.UsedAs<number>?,
    OnPurchase: (index: number, amount: number) -> boolean?,
    OnClose: () -> ()
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Selection and Purchase State
    local choices = scope:Value(Cart.SelectAll(peek(props.Entries), {}, true))
    local busy = scope:Value(false)
    local uncertain = scope:Value(false)
    local status = scope:Value("")
    local alive = true
    table.insert(scope, function()
        alive = false
    end)

    local summary = scope:Computed(function(use)
        return Cart.Summarize(use(props.Entries), use(choices))
    end)
    local disabled = scope:Computed(function(use)
        return use(busy) or use(uncertain) or not use(summary).CanPurchase
    end)
    local statusText = scope:Computed(function(use)
        local message = use(status)
        local cart = use(summary)
        if message ~= "" then
            return message
        elseif #use(props.Entries) == 0 then
            return "No items with stock remaining."
        elseif not cart.Affordable then
            return "Not enough currency for the selected items."
        elseif not cart.HasSpace then
            return "Not enough inventory space for the selected items."
        end
        return `{cart.SelectedCount} Selected · {Utils.formatNumber(cart.PurchaseAmount)} Purchases`
    end)

    -- Styling
    local gradient = props.Gradient or Colors.Gradients.BrightBlue
    local deviceScale = props.DeviceScale or scope:DeviceScale()

    -- Functions
    local function changeChoice(index, selected, amount)
        if peek(busy) or peek(uncertain) then
            return
        end
        status:set("")
        choices:set(Cart.SetChoice(peek(props.Entries), peek(choices), index, selected, amount))
    end

    local function selectAll()
        if peek(busy) or peek(uncertain) then
            return
        end
        status:set("")
        choices:set(Cart.SelectAll(peek(props.Entries), peek(choices), not peek(summary).AllSelected))
    end

    local function clearSelection()
        if peek(busy) or peek(uncertain) then
            return
        end
        status:set("")
        choices:set({})
    end

    local function purchaseSelected()
        if peek(disabled) then
            return
        end

        local purchases = peek(summary).Purchases
        busy:set(true)
        status:set("Buying selected items…")

        local outcome, completed = Cart.Purchase(purchases, {
            IsAlive = function()
                return alive
            end,
            GetEntries = function()
                return peek(props.Entries)
            end,
            OnPurchase = props.OnPurchase,
            OnConfirmed = function(index, count)
                local updated = table.clone(peek(choices))
                updated[index] = nil
                choices:set(updated)
                status:set(`Bought {count} of {#purchases} selections…`)
            end
        })
        if not alive then
            return
        end

        busy:set(false)
        if outcome == "Success" then
            status:set(`Purchased {completed} selections!`)
            scope:PlaySound("Buy", 0.1)
        elseif outcome == "Unknown" then
            uncertain:set(true)
            status:set(`{completed} confirmed. Close this list and check your inventory before retrying.`)
        elseif outcome == "Changed" then
            status:set(`{completed} purchased. Shop availability changed; review the remaining selection.`)
        else
            status:set(`{completed} purchased. Purchase stopped; review your stock, balance, and inventory.`)
        end
    end

    local function close()
        if not peek(busy) then
            props.OnClose()
        end
    end

    -- Layout
    return scope:Menu({
        Name = "ShopBuyAll",
        Size = UDim2.fromOffset(1140, 720),
        Title = "Buy All",
        Gradient = gradient,
        DeviceScale = deviceScale,
        HideCloseButton = busy,
        OnClose = close,

        HeaderChildren = scope:StyledTextLabel({
            Size = UDim2.fromScale(1, 1),
            Text = props.ShopName or "Shop",
            TextSize = 20,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTransparency = 0.15
        }),

        [Children] = scope:Block({
            Name = "Content",
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            Padding = UDim.new(0, 12),

            [Children] = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 16),
                    PaddingBottom = UDim.new(0, 16),
                    PaddingLeft = UDim.new(0, 16),
                    PaddingRight = UDim.new(0, 16)
                },
                scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = "Select items and quantities, then buy your selection.",
                    TextSize = 16,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                    TextTransparency = 0.15
                }),
                Items = scope:DarkGrayBlock({
                    Name = "ItemList",
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    LayoutOrder = 10,

                    Content = scope:VirtualScroller({
                        Size = UDim2.fromScale(1, 1),
                        ItemHeight = 128,
                        ItemPadding = 0,
                        ItemCount = scope:Length(props.Entries),
                        UIScale = deviceScale,
                        ScrollBarImageColor3 = Colors.White,
                        ScrollBarThickness = 6,
                        BackgroundTransparency = 1,

                        RenderItem = function(scope, index)
                            return scope:New "Frame" {
                                Name = "ItemRow",
                                Size = UDim2.new(1, 0, 0, 128),
                                BackgroundTransparency = 1,

                                [Children] = scope:Row({
                                    Entry = scope:KeyOf(props.Entries, index),
                                    Choices = choices,
                                    Busy = scope:Or(busy, uncertain),
                                    Gradient = gradient,
                                    OnChange = changeChoice
                                })
                            }
                        end,

                        [Children] = scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 8),
                            PaddingBottom = UDim.new(0, 8)
                        }
                    }),

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }),
                Totals = scope:Block({
                    Size = UDim2.new(1, 0, 0, 68),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 16),
                    LayoutOrder = 20,

                    [Children] = {
                        scope:StyledTextLabel({
                            Size = UDim2.fromOffset(132, 28),
                            Text = "Total Cost",
                            TextSize = 22,
                            TextXAlignment = Enum.TextXAlignment.Left
                        }),
                        scope:StyledScrollingFrame({
                            Name = "CurrencyTotals",
                            Size = UDim2.fromScale(0, 1),
                            FillDirection = Enum.FillDirection.Horizontal,
                            ScrollingDirection = Enum.ScrollingDirection.X,
                            AutomaticCanvasSize = Enum.AutomaticSize.X,
                            Padding = UDim.new(0, 16),
                            PaddingLeft = UDim.new(0, 8),
                            PaddingRight = UDim.new(0, 8),
                            PaddingTop = UDim.new(0, 6),
                            PaddingBottom = UDim.new(0, 6),
                            UIScale = deviceScale,
                            LayoutOrder = 1,

                            Content = scope:ForPairs(
                                scope:KeyOf(summary, "Currencies"),
                                function(use, scope, index, currency)
                                    local total = scope:Fallback(scope:KeyOf(summary, "Totals", currency), {
                                        Price = 0,
                                        Balance = 0
                                    })
                                    return currency,
                                        scope:DarkGrayBlock({
                                            Size = UDim2.fromOffset(236, 50),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 8),
                                            LayoutOrder = index,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 10),
                                                    PaddingRight = UDim.new(0, 10)
                                                },
                                                scope:AssetIcon({
                                                    Size = UDim2.fromOffset(36, 36),
                                                    Asset = currency
                                                }),
                                                scope:Block({
                                                    Size = UDim2.fromScale(0, 0),
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    LayoutOrder = 1,

                                                    [Children] = {
                                                        scope:StyledTextLabel({
                                                            Name = "TotalPrice",
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            Text = scope:Output(
                                                                Utils.formatNumber,
                                                                scope:KeyOf(total, "Price")
                                                            ),
                                                            TextSize = 22,
                                                            TextColor3 = scope:Computed(function(use)
                                                                local total = use(total)
                                                                return if total.Price > total.Balance
                                                                    then Color3.fromRGB(255, 110, 100)
                                                                    else Colors.White
                                                            end)
                                                        }),
                                                        scope:StyledTextLabel({
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            Text = scope:Computed(function(use)
                                                                return `Owned: {Utils.formatNumber(use(total).Balance)}`
                                                            end),
                                                            TextSize = 14,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.SemiBold
                                                            ),
                                                            TextTransparency = 0.2,
                                                            LayoutOrder = 1
                                                        })
                                                    }
                                                })
                                            }
                                        })
                                end
                            ),

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        })
                    }
                }),
                Status = scope:StyledTextLabel({
                    Name = "PurchaseStatus",
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = statusText,
                    TextSize = 16,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = true,
                    LayoutOrder = 30
                }),
                Actions = scope:Block({
                    Size = UDim2.new(1, 0, 0, 52),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 12),
                    LayoutOrder = 40,

                    [Children] = {
                        scope:PrimaryButton({
                            Name = "SelectAll",
                            Size = UDim2.fromOffset(190, 52),
                            Text = scope:Switch(scope:KeyOf(summary, "AllSelected"))({
                                [true] = "Deselect All",
                                Default = "Select All"
                            }),
                            TextSize = 22,
                            Gradient = gradient,
                            Disabled = scope:Or(busy, uncertain),
                            LayoutOrder = 1,

                            [OnEvent("Activated")] = selectAll
                        }),
                        scope:PrimaryButton({
                            Name = "Clear",
                            Size = UDim2.fromOffset(140, 52),
                            Text = "Clear",
                            TextSize = 22,
                            Gradient = Colors.Gradients.Grey,
                            Disabled = scope:Or(busy, uncertain),
                            LayoutOrder = 2,

                            [OnEvent("Activated")] = clearSelection
                        }),
                        scope:New "Frame" {
                            Size = UDim2.fromScale(0, 1),
                            BackgroundTransparency = 1,
                            LayoutOrder = 3,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        },
                        scope:PrimaryButton({
                            Name = "BuySelected",
                            Size = UDim2.fromOffset(264, 52),
                            Text = scope:Switch(busy)({
                                [true] = "Buying…",
                                Default = "Buy Selected"
                            }),
                            TextSize = 24,
                            Gradient = Colors.Gradients.Green,
                            Disabled = disabled,
                            LayoutOrder = 4,

                            [OnEvent("Activated")] = purchaseSelected
                        })
                    }
                })
            }
        })
    })
end
