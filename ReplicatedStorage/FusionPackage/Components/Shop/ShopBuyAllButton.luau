local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local ShopDataProcessor = require(Package.Components.Processors.ShopData)
local ShopItemProcessor = require(Package.Components.Processors.ShopItem)
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PrimaryButton = PrimaryButton,
    ShopCartProcessor = require(Package.Components.Processors.ShopCart),
    ShopBuyAll = require(Package.Components.Shop.ShopBuyAll),
    Prompt = require(Package.Components.Base.Prompt)
}

export type Properties = PrimaryButton.Properties & {
    ShopStates: ShopDataProcessor.State,
    ItemProcessor: typeof(ShopItemProcessor)?,
    ShowWhenUnavailable: Fusion.UsedAs<boolean>?,
    OnPurchase: ((number, number) -> boolean?)?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Shop State
    local cart = scope:ShopCartProcessor(props)
    local isOpen = scope:Value(false)
    local shopStates = props.ShopStates

    -- Functions
    local function open()
        if peek(isOpen) or peek(props.Disabled) or not peek(cart.HasStock) then
            return
        end

        local dataKey = peek(shopStates.DataKey)
        local shopKey = peek(shopStates.ShopKey)
        local promptScope = scope:innerScope()
        isOpen:set(true)

        table.insert(promptScope, function()
            isOpen:set(false)
        end)
        local function close()
            promptScope:doCleanup()
        end

        -- The parent shop can change tabs or close while this prompt is open.
        local shopContext = promptScope:Computed(function(use)
            return tostring(use(shopStates.DataKey)) .. "/" .. tostring(use(shopStates.ShopKey))
        end)
        promptScope:Observer(shopContext):onChange(close)

        promptScope:Prompt({
            UniqueID = "ShopBuyAll",
            NextStackOrder = true,
            ClearOnInput = false,
            SinkInput = true,

            Constructor = function(scope)
                local scope = innerScope(scope, Fusion, State, Components)
                return scope:ShopBuyAll({
                    Entries = cart.Entries,
                    ShopName = shopStates.Name,
                    Gradient = scope:Fallback(shopStates.Gradient, Colors.Gradients.BrightBlue),
                    OnClose = close,
                    OnPurchase = props.OnPurchase or function(index, amount)
                        return Actions.ShopPurchaseItem(dataKey, shopKey, index, amount)
                    end
                })
            end
        })
    end

    return scope:PrimaryButton(Utils.merge(props, {
        Name = "BuyAll",
        Text = "Buy All",
        TextSize = props.TextSize or 22,
        Gradient = props.Gradient or Colors.Gradients.Green,
        Visible = scope:Or(props.ShowWhenUnavailable, cart.HasStock),
        Disabled = scope:Or(isOpen, props.Disabled, scope:Not(cart.HasStock)),

        [Keys.Tooltip] = scope:Computed(function(use)
            if use(props.Disabled) then
                return "This shop is not available yet."
            elseif not use(cart.HasStock) then
                return "No limited-stock items are available to buy."
            end
            return "Choose items and quantities to buy together."
        end),

        [OnEvent("Activated")] = open
    }))
end
