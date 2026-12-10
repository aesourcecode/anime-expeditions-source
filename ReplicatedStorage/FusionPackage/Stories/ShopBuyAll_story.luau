local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    ShopBuyAll = require(Package.Components.Shop.ShopBuyAll),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

local fixtures = {
    { Asset = "TraitReroll", Stock = 10, Price = 60, Amount = 1, Currency = "RaidToken" },
    { Asset = "StatReroll", Stock = 20, Price = 30, Amount = 1, Currency = "RaidToken" },
    { Asset = "EquipmentReroll", Stock = 5, Price = 100, Amount = 2, Currency = "RaidToken" },
    { Asset = "StatLock", Stock = 3, Price = 120, Amount = 1, Currency = "Gem" },
    { Asset = "Gem", Stock = 8, Price = 10, Amount = 25, Currency = "RaidToken" },
    { Asset = "Gold", Stock = 2, Price = 0, Amount = 100, Currency = "RaidToken" }
}

return function(target, parentScope)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- Isolated Fixtures
    local generation = scope:Value(1)
    local scenario = scope:Value("Normal")
    local stock = scope:Value({})
    local balances = scope:Value({ RaidToken = 5000, Gem = 1000 })
    local open = scope:Value(true)
    local canvas = scope:Value()
    local canvasSize = scope:PropertyOf(canvas, "AbsoluteSize")
    local scale = scope:Computed(function(use)
        local size = use(canvasSize) or Vector2.new(1280, 820)
        return math.min((size.X - 80) / 1140, (size.Y - 48) / 720, 1)
    end)
    local assetStates = {}
    for index, fixture in fixtures do
        assetStates[index] = scope:AssetDataProcessor({
            Asset = fixture.Asset
        })
    end

    local entries = scope:Computed(function(use)
        local result = {}
        local remaining = use(stock)
        local currencyBalances = use(balances)
        local mode = use(scenario)
        local count = if mode == "Long List" then 18 else #fixtures
        if mode == "Empty" then
            return result
        end

        for index = 1, count do
            local fixtureIndex = (index - 1) % #fixtures + 1
            local fixture = fixtures[fixtureIndex]
            local amountLeft = remaining[index] or fixture.Stock
            if amountLeft <= 0 then
                continue
            end

            table.insert(result, {
                Index = index,
                Identity = tostring(index),
                Asset = fixture.Asset,
                DisplayName = use(assetStates[fixtureIndex].DisplayName) or fixture.Asset,
                Amount = fixture.Amount,
                Stock = amountLeft,
                MaxAmount = amountLeft,
                Price = fixture.Price,
                Currency = fixture.Currency,
                Balance = currencyBalances[fixture.Currency],
                OwnedAmount = 0,
                InventoryLimit = math.huge,
                ItemStates = Utils.merge(assetStates[fixtureIndex], {
                    Amount = fixture.Amount
                })
            })
        end
        return result
    end)

    -- Fixture Actions
    local function reset(mode)
        scenario:set(mode)
        stock:set({})
        balances:set({
            RaidToken = if mode == "Low Balance" then 38 else 5000,
            Gem = if mode == "Low Balance" then 20 else 1000
        })
        generation:set(peek(generation) + 1)
        open:set(true)
    end

    local function purchase(index, amount)
        if peek(scenario) == "Reject Second" and index == 2 then
            return false
        end
        if peek(scenario) == "Slow" then
            task.wait(1)
        end

        local fixture = fixtures[(index - 1) % #fixtures + 1]
        local updatedStock = table.clone(peek(stock))
        local updatedBalances = table.clone(peek(balances))
        local available = updatedStock[index] or fixture.Stock
        local price = fixture.Price * amount
        if available < amount or updatedBalances[fixture.Currency] < price then
            return false
        end
        updatedStock[index] = available - amount
        updatedBalances[fixture.Currency] -= price
        stock:set(updatedStock)
        balances:set(updatedBalances)
        return true
    end

    -- Preview
    scope:New "Frame" {
        Name = "ShopBuyAllStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(18, 20, 26),
        Parent = target,

        [Children] = {
            scope:Block({
                Size = UDim2.new(1, -32, 0, 42),
                Position = UDim2.fromOffset(16, 12),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),

                [Children] = scope:ForPairs(
                    { "Normal", "Low Balance", "Empty", "Long List", "Reject Second", "Slow" },
                    function(use, scope, index, mode)
                        return mode,
                            scope:PrimaryButton({
                                Name = mode,
                                Size = UDim2.fromOffset(144, 40),
                                Text = mode,
                                TextSize = 18,
                                Gradient = Colors.Gradients.Grey,
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    reset(mode)
                                end
                            })
                    end
                )
            }),
            canvas:set(scope:New "Frame" {
                Name = "Canvas",
                Size = UDim2.new(1, 0, 1, -110),
                Position = UDim2.fromOffset(0, 80),
                BackgroundTransparency = 1,

                [Children] = scope:Computed(function(use, scope)
                    use(generation)
                    if not use(open) then
                        return
                    end

                    return scope:ShopBuyAll({
                        Entries = entries,
                        ShopName = "Shop Preview",
                        Gradient = Colors.Gradients.BrightBlue,
                        DeviceScale = scale,
                        OnPurchase = purchase,
                        OnClose = function()
                            open:set(false)
                        end
                    })
                end)
            }),
            scope:StyledTextLabel({
                Size = UDim2.new(1, -32, 0, 24),
                Position = UDim2.new(0, 16, 1, -28),
                Text = "UI Labs preview · Purchases use isolated fixtures. Choose a scenario to reset or reopen.",
                TextSize = 14,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
            })
        }
    }

    return function()
        scope:doCleanup()
    end
end
