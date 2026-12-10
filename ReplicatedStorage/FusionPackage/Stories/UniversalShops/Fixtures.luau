local Package = script:FindFirstAncestor("FusionPackage")

local Catalog = require(Package.Components.Processors.ShopDirectory.Catalog)
local Dependencies = require(Package.Dependencies)
local EventFrame = require(Package.Components.Base.StyledBlock.Themed.DarkGray)
local Fusion = require("@packages/Fusion")
local ShopData = require(Package.Components.Processors.ShopData)
local ShopItem = require(Package.Components.Processors.ShopItem)
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek

return function(parentScope)
    local scope = Fusion.innerScope(parentScope, Fusion, State)
    local now = scope:ServerTime()
    local shopData = scope:Value({})
    local playerData = scope:Value({ Settings = { FavoriteShops = {} }, ShopData = {} })
    local balances = scope:Value({})
    local scenario = scope:Value("Normal")
    local status = scope:Value("Isolated preview. Purchases and favorites change fixture data only.")

    local function reset(mode)
        scenario:set(mode or "Normal")
        local data, money = {}, {}
        if mode ~= "Empty" then
            for dataKey, definitions in Dependencies.Information.Shops do
                data[dataKey] = { DataKey = dataKey, Shops = {}, ResetKeys = {} }
                for shopKey, definition in definitions do
                    if definition.DisableInit then
                        continue
                    end
                    data[dataKey].Shops[shopKey] = table.clone(definition)
                    if definition.Currency then
                        money[definition.Currency] = 100000
                    end
                    for _, item in definition.Items or {} do
                        if item.Currency then
                            money[item.Currency] = 100000
                        end
                    end
                end
            end
        end
        if mode == "Both Timers" then
            data.EventShop.Shops.KaijuEvent.RestockTime = 3600
        end
        if mode == "Long List" then
            for index = 4, 20 do
                local shop = table.clone(data.RaidShop.Shops.RaidShop1)
                shop.Name = `Raid Shop Preview {index}`
                data.RaidShop.Shops[`RaidShop{index}`] = shop
            end
        end
        shopData:set(data)
        balances:set(money)
        playerData:set({ Settings = { FavoriteShops = {} }, ShopData = {} })
        status:set("Isolated preview. Purchases and favorites change fixture data only.")
    end
    reset("Normal")

    local keys = scope:Output(Catalog.Keys, shopData)
    local entries = scope:ForPairs(scope:StableKeys(keys), function(use, scope, id)
        local dataKey, shopKey = Catalog.SplitId(id)
        local states = ShopData(scope, {
            DataKey = dataKey,
            ShopKey = shopKey,
            ShopData = shopData,
            PlayerData = playerData
        })
        local event
        if dataKey == "EventShop" then
            local endTime = peek(now) + (if shopKey == "KaijuEvent" then 7260 else 84600)
            local permanent = shopKey == "EventCoin"
            local started = scope:Computed(function(use)
                return use(scenario) ~= "Future Event" or shopKey ~= "KaijuEvent"
            end)
            event = {
                TimerText = scope:Computed(function(use)
                    if permanent then
                        return "Permanent"
                    end
                    if not use(started) then
                        return "Starts in 2h"
                    end
                    return "Ends in " .. Utils.formatTime(math.max(endTime - use(now), 0), 2, "Short")
                end),
                EndTime = if permanent then nil else endTime,
                HasStarted = started,
                HasEnded = false,
                IsPermanent = permanent,
                ActiveGradient = states.Gradient,
                StyledFrame = EventFrame
            }
        end
        local name = scope:Computed(function(use)
            local name = use(states.Name) or shopKey
            return if name == "General" then Catalog.FamilyName(dataKey) else name
        end)
        return id,
            {
                Id = id,
                DataKey = dataKey,
                ShopKey = shopKey,
                Name = name,
                Family = Catalog.FamilyName(dataKey),
                ShopStates = states,
                EventStates = event,
                Available = if event then event.HasStarted else true,
                Favorited = scope:IsValid(scope:KeyOf(playerData, "Settings", "FavoriteShops", dataKey, shopKey)),
                SearchText = scope:Computed(function(use)
                    local terms = { use(name), Catalog.FamilyName(dataKey), use(states.Currency) or "" }
                    for _, item in use(states.Items) do
                        table.insert(terms, Dependencies.Information:GetAssetDisplayName(item.Name) or item.Name)
                    end
                    return table.concat(terms, " ")
                end)
            }
    end)

    local function itemProcessor(scope, props)
        local states = ShopItem(scope, props)
        local balance = scope:KeyOf(balances, states.Currency)
        local maximum = scope:Computed(function(use)
            local price = use(states.Price) or 0
            local affordable = if price > 0 then math.floor((use(balance) or 0) / price) else math.huge
            return math.max(math.min(use(states.Stock) or 0, affordable), 0)
        end)
        return Utils.merge(states, {
            OwnedAmount = 0,
            InventoryLimit = math.huge,
            CurrencyAmount = balance,
            PurchasableAmount = maximum,
            Purchasable = scope:IsGreaterThan(maximum, 0),
            HasInsufficientSpace = false
        })
    end

    local function purchase(dataKey, shopKey, index, amount)
        local item = peek(shopData)[dataKey].Shops[shopKey].Items[index]
        local currency = item.Currency or peek(shopData)[dataKey].Shops[shopKey].Currency
        local price = math.max((item.Price or 0) - (item.Discount or 0), 0) * amount
        local data = table.clone(peek(playerData))
        data.ShopData = table.clone(data.ShopData)
        data.ShopData.PurchaseHistory = table.clone(data.ShopData.PurchaseHistory or {})
        local history = data.ShopData.PurchaseHistory
        history[dataKey] = table.clone(history[dataKey] or {})
        history[dataKey][shopKey] = table.clone(history[dataKey][shopKey] or {})
        local previous = history[dataKey][shopKey][item.Name] or 0
        if (item.Stock or math.huge) - previous < amount or (peek(balances)[currency] or 0) < price then
            return false
        end
        history[dataKey][shopKey][item.Name] = previous + amount
        local money = table.clone(peek(balances))
        money[currency] -= price
        balances:set(money)
        playerData:set(data)
        status:set(`Fixture purchase: {amount} × {item.Name}`)
        return true
    end

    local function favorite(entry)
        local data = table.clone(peek(playerData))
        data.Settings = table.clone(data.Settings)
        data.Settings.FavoriteShops = table.clone(data.Settings.FavoriteShops)
        local favorites = data.Settings.FavoriteShops
        favorites[entry.DataKey] = table.clone(favorites[entry.DataKey] or {})
        favorites[entry.DataKey][entry.ShopKey] = if peek(entry.Favorited) then nil else os.time()
        playerData:set(data)
        status:set(`Updated fixture favorite: {peek(entry.Name)}`)
    end

    return {
        Entries = entries,
        ShopData = shopData,
        PlayerData = playerData,
        ItemProcessor = itemProcessor,
        Purchase = purchase,
        Favorite = favorite,
        Reset = reset,
        Status = status
    }
end
