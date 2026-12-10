local Cart = {}

export type Entry = {
    Index: number,
    Identity: string,
    Asset: string,
    InventoryKey: string?,
    DisplayName: string,
    Amount: number,
    Stock: number,
    MaxAmount: number,
    Price: number,
    Currency: string,
    Balance: number,
    OwnedAmount: number,
    InventoryLimit: number,
    ItemStates: any
}

export type Choice = {
    Identity: string,
    Price: number,
    Amount: number,
    Selected: boolean
}

export type Choices = { [number]: Choice }

function Cart.GetMaximum(stock: number, inventoryLimit: number, owned: number, amount: number): number
    if not math.isfinite(stock) or stock < 1 or amount <= 0 then
        return 0
    end

    local inventorySpace = math.max(inventoryLimit - owned, 0)
    return math.max(0, math.floor(math.min(stock, inventorySpace / amount, 100_000)))
end

function Cart.GetChoice(entry: Entry, choices: Choices): Choice
    local choice = choices[entry.Index]
    local isCurrent = choice and choice.Identity == entry.Identity and choice.Price == entry.Price
    local amount = if isCurrent then choice.Amount else entry.MaxAmount
    local maximum = math.max(entry.MaxAmount, 0)

    return {
        Identity = entry.Identity,
        Price = entry.Price,
        Amount = math.clamp(math.floor(amount), math.min(1, maximum), maximum),
        Selected = isCurrent and choice.Selected and maximum > 0 or false
    }
end

function Cart.SetChoice(
    entries: { Entry },
    choices: Choices,
    index: number,
    selected: boolean?,
    amount: number?
): Choices
    local output = table.clone(choices)
    for _, entry in entries do
        if entry.Index ~= index then
            continue
        end

        local choice = Cart.GetChoice(entry, choices)
        if selected ~= nil then
            choice.Selected = selected and entry.MaxAmount > 0
        end
        if amount ~= nil and math.isfinite(amount) then
            choice.Amount = math.clamp(math.floor(amount), math.min(1, entry.MaxAmount), entry.MaxAmount)
        end
        output[index] = choice
        break
    end
    return output
end

function Cart.SelectAll(entries: { Entry }, choices: Choices, selected: boolean): Choices
    local output = {}
    local reserved = {}
    for _, entry in entries do
        local choice = Cart.GetChoice(entry, choices)
        local key = entry.InventoryKey or entry.Asset
        local available = math.max(entry.InventoryLimit - entry.OwnedAmount - (reserved[key] or 0), 0)
        local maximum = math.min(entry.MaxAmount, math.floor(available / entry.Amount))
        choice.Selected = selected and maximum > 0
        if choice.Selected then
            choice.Amount = math.min(choice.Amount, maximum)
            reserved[key] = (reserved[key] or 0) + choice.Amount * entry.Amount
        end
        output[entry.Index] = choice
    end
    return output
end

function Cart.Summarize(entries: { Entry }, choices: Choices)
    local totals = {}
    local purchases = {}
    local inventories = {}
    local selectableCount = 0
    local affordable = true
    local hasSpace = true
    local purchaseAmount = 0

    for _, entry in entries do
        local choice = Cart.GetChoice(entry, choices)
        if entry.MaxAmount > 0 then
            selectableCount += 1
        end

        if not totals[entry.Currency] then
            totals[entry.Currency] = {
                Currency = entry.Currency,
                Price = 0,
                Balance = entry.Balance
            }
        end
        totals[entry.Currency].Balance = math.min(totals[entry.Currency].Balance, entry.Balance)

        if not choice.Selected or choice.Amount < 1 then
            continue
        end

        totals[entry.Currency].Price += choice.Amount * entry.Price
        local key = entry.InventoryKey or entry.Asset
        inventories[key] = (inventories[key] or 0) + choice.Amount * entry.Amount
        purchaseAmount += choice.Amount
        table.insert(purchases, {
            Index = entry.Index,
            Identity = entry.Identity,
            Amount = choice.Amount,
            Price = entry.Price,
            Currency = entry.Currency
        })
    end

    for _, entry in entries do
        local key = entry.InventoryKey or entry.Asset
        if (inventories[key] or 0) > math.max(entry.InventoryLimit - entry.OwnedAmount, 0) then
            hasSpace = false
        end
    end

    local currencies = {}
    for currency, total in totals do
        affordable = affordable and total.Price <= total.Balance
        table.insert(currencies, currency)
    end
    table.sort(currencies)

    return {
        Totals = totals,
        Currencies = currencies,
        Purchases = purchases,
        SelectedCount = #purchases,
        PurchaseAmount = purchaseAmount,
        AllSelected = selectableCount > 0 and #purchases == selectableCount,
        Affordable = affordable,
        HasSpace = hasSpace,
        CanPurchase = #purchases > 0 and affordable and hasSpace
    }
end

-- Use the existing acknowledged purchase route for every line. A failed or unknown result
-- stops the batch; confirmed purchases are never retried automatically.
function Cart.Purchase(purchases, callbacks)
    local completed = 0
    for _, purchase in purchases do
        if not callbacks.IsAlive() then
            return "Closed", completed
        end

        local entry
        for _, current in callbacks.GetEntries() do
            if current.Index == purchase.Index then
                entry = current
                break
            end
        end
        if
            not entry
            or entry.Identity ~= purchase.Identity
            or entry.Price ~= purchase.Price
            or entry.Currency ~= purchase.Currency
            or entry.MaxAmount < purchase.Amount
            or entry.Balance < purchase.Price * purchase.Amount
        then
            return "Changed", completed
        end

        local success, result = pcall(callbacks.OnPurchase, purchase.Index, purchase.Amount)
        if not success or result == nil then
            return "Unknown", completed
        end
        if result ~= true then
            return "Rejected", completed
        end
        completed += 1

        if not callbacks.IsAlive() then
            return "Closed", completed
        end
        callbacks.OnConfirmed(purchase.Index, completed)
    end
    return "Success", completed
end

return Cart
