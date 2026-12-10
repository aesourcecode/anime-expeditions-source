local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    AmountPrompt = require(Package.Components.Prompts.Amount),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    InventoryLimitProcessor = require(Package.Components.Processors.InventoryLimit)
}

type Properties = {
    InventoryType: Fusion.UsedAs<string>?,
    OnConfirm: (amount: number) -> (),
    [any]: any
}
local DefaultProperties: Properties = {
    InventoryType = "Unit"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local amount = scope:Value(1)
    local limitStates = scope:InventoryLimitProcessor(props.InventoryType)
    local itemStates = scope:ItemProcessor({
        Asset = limitStates.SlotCurrency
    })

    local maxExpandAmount = scope:Computed(function(use, scope: typeof(scope))
        local maxLimit = use(limitStates.MaxLimit) or 500
        local currentLimit = use(limitStates.ExpandedLimit) or 100
        local expandCost = use(limitStates.SlotCost) or 1
        local costItemOwned = use(itemStates.OwnedAmount) or 0

        local slotsLeft = math.clamp(maxLimit - currentLimit, 0, maxLimit)
        local sufficientAmount = math.floor(costItemOwned / expandCost)
        return math.max(math.min(slotsLeft, sufficientAmount), 1)
    end)
    local newLimit = scope:Computed(function(use, scope: typeof(scope))
        local currentLimit = use(limitStates.ExpandedLimit) or 100
        local amount = use(amount)
        return currentLimit + amount
    end)

    scope:AmountPrompt({
        Value = amount,
        Min = 1,
        Max = maxExpandAmount,
        Price = limitStates.SlotCost,
        Currency = itemStates.Asset,
        StackOrder = props.StackOrder,

        Title = scope:Output(string.format, "%s Inventory Expansion", props.InventoryType),
        Icon = Images.Icons_26px.Add,
        Text = "How many slots would you like to purchase?",
        SubText = scope:Computed(function(use, scope: typeof(scope))
            local newLimit = use(newLimit)
            return `(New Limit: {Utils.formatNumber(newLimit)} Slots)`
        end),
        PlaceholderText = scope:Computed(function(use, scope: typeof(scope))
            local maxExpandAmount = use(maxExpandAmount)
            return `({1} - {maxExpandAmount})`
        end),

        OnAccept = function()
            props.OnConfirm(peek(amount))
        end,
        OnCancel = function() end
    })
    return scope
end
