local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AmountPrompt = require(Package.Components.Prompts.Amount)
local ShopDataProcessor = require(Package.Components.Processors.ShopData)
local ShopItemProcessor = require(Package.Components.Processors.ShopItem)
local Components = {
    ShopDataProcessor = require(Package.Components.Processors.ShopData),
    ShopItemProcessor = require(Package.Components.Processors.ShopItem),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    AmountPrompt = require(Package.Components.Prompts.Amount)
}

type Properties = AmountPrompt.Properties & ShopItemProcessor.Properties & ShopDataProcessor.Properties & {
    ShopStates: ShopDataProcessor.State?,
    ItemStates: ShopItemProcessor.State?,
    ConfirmSinglePurchase: boolean?,

    OnPurchase: (amount: number?) -> ()
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)

    -- States
    props.ShopStates = props.ShopStates or promptScope:ShopDataProcessor(props)
    local itemStates: ShopItemProcessor.State = props.ItemStates or promptScope:ShopItemProcessor(props)

    -- Functions
    local function purchase(amount: number?)
        promptScope:doCleanup()

        local result = props.OnPurchase(amount)
        if result ~= false then
            promptScope:PlaySound("Buy", 0.1)
        end
    end
    local function cancel(amount: number?)
        promptScope:doCleanup()
    end

    -- Prompt
    local purchasableAmount = peek(itemStates.PurchasableAmount)
    if purchasableAmount > 1 then
        local buyAmount = promptScope:Value(1)
        local intro = promptScope:Intro(4)

        promptScope:Observer(buyAmount):onChange(function()
            intro:setPosition(0)
        end)

        Components.AmountPrompt(
            scope,
            Utils.merge(props, {
                Value = buyAmount,
                Min = 1,
                Max = itemStates.PurchasableAmount,
                Currency = itemStates.Currency,
                CurrencyAmount = itemStates.CurrencyAmount,
                Price = itemStates.Price,
                StackOrder = 10,

                Title = "Buy Amount",
                Icon = Images.Icons_26px.Settings,
                Text = `How much would you like to buy?`,
                SubText = promptScope:Computed(function(use, scope: typeof(scope))
                    local displayName = use(itemStates.DisplayName)
                    local amount = use(itemStates.Amount) or 1
                    local buyAmount = use(buyAmount)
                    local intro = use(intro)

                    local transparency = math.lerp(0, 0.5, intro)
                    local text = `{Utils.formatNumber(amount * buyAmount)}x {displayName}`
                    local formattedText = Utils.transparency(Utils.weight(text, "ExtraBold"), transparency)

                    return `(Buying {formattedText})`
                end),
                PlaceholderText = promptScope:Computed(function(use, scope: typeof(scope))
                    local maxAmount = use(itemStates.PurchasableAmount)
                    local formattedAmount = Utils.formatNumber(maxAmount)
                    return `({1} - {formattedAmount})`
                end),

                OnAccept = purchase,
                OnCancel = cancel
            })
        )
    elseif props.ConfirmSinglePurchase then
        Components.ConfirmationPrompt(scope, {
            Title = "Buy Confirmation",
            Text = promptScope:Output(string.format, "Are you sure you would like to buy the following?"),
            SubText = promptScope:Output(string.format, "(%s)", itemStates.DisplayName),

            Price = itemStates.Price,
            Currency = itemStates.Currency,
            CurrencyAmount = itemStates.CurrencyAmount,
            Assets = props.Assets,
            BuyText = "Buy 1x",
            OnAccept = purchase,
            OnCancel = cancel
        })
    else
        purchase()
    end
end
