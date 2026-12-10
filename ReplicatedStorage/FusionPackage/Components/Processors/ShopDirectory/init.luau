local Package = script:FindFirstAncestor("FusionPackage")

local Catalog = require(script.Catalog)
local Dependencies = require(Package.Dependencies)
local EventProcessor = require(Package.Components.Processors.Event)
local Fusion = require("@packages/Fusion")
local ShopDataProcessor = require(Package.Components.Processors.ShopData)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    ShopDataProcessor = require(Package.Components.Processors.ShopData),
    EventProcessor = require(Package.Components.Processors.Event)
}

export type Properties = {
    ShopData: Fusion.UsedAs<{ [string]: any }>?,
    PlayerData: Fusion.UsedAs<{ [string]: any }>?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Registered Shops
    local shopData = props.ShopData or Dependencies.ShopData
    local playerData = props.PlayerData or Dependencies.PlayerData
    local keys = scope:Computed(function(use)
        local registered = {}
        -- Replica hooks wrap each shop family in its own Fusion value.
        for dataKey, group in use(shopData) or {} do
            registered[dataKey] = use(group)
        end
        return Catalog.Keys(registered)
    end)
    local favorites = scope:TKeyOf(playerData, { "Settings", "FavoriteShops" }, {})

    -- Event Definitions
    local eventKeys = scope:Computed(function(use)
        local output = {}
        for _, definitions in
            {
                Dependencies.Information.Events,
                use(Dependencies.EventInfo) or {},
                use(Dependencies.EventData) or {}
            }
        do
            for id, definition in definitions do
                if type(id) == "string" and type(definition) == "table" then
                    output[id] = true
                end
            end
        end
        return output
    end)
    local events = scope:ForPairs(eventKeys, function(use, scope: typeof(scope), id)
        return id, scope:EventProcessor({ EventId = id })
    end)

    local entries = scope:ForPairs(scope:StableKeys(keys), function(use, scope: typeof(scope), id)
        local dataKey, shopKey = Catalog.SplitId(id)
        local key = { DataKey = dataKey, ShopKey = shopKey }
        local shopStates = scope:ShopDataProcessor({
            DataKey = key.DataKey,
            ShopKey = key.ShopKey,
            ShopData = shopData,
            PlayerData = playerData
        })
        local definition = scope:KeyOf(shopData, key.DataKey, "Shops", key.ShopKey)
        local family = Catalog.FamilyName(key.DataKey)
        local name = scope:Computed(function(use)
            local shopName = use(shopStates.Name) or key.ShopKey
            return if shopName == "General" then family else shopName
        end)
        local eventStates = scope:Computed(function(use)
            if key.DataKey ~= "EventShop" then
                return nil
            end
            local best, bestId, bestRank
            for eventId, states in use(events) do
                -- Wandering Trader's server registers its shop under the event id.
                if use(states.ShopKey) ~= key.ShopKey and eventId ~= key.ShopKey then
                    continue
                end
                local rank = if use(states.IsPermanent) and use(states.HasStarted)
                    then 0
                    elseif use(states.IsActive) then 1
                    elseif use(states.HasStarted) then 2
                    else 3
                if bestRank == nil or rank < bestRank or rank == bestRank and eventId < bestId then
                    best, bestId, bestRank = states, eventId, rank
                end
            end
            return best
        end)
        local available = scope:Computed(function(use)
            if not use(definition) then
                return false
            end
            local event = use(eventStates)
            return event == nil or use(event.HasStarted) == true
        end)
        local searchText = scope:Computed(function(use)
            local terms = { use(name), family, key.ShopKey }
            for _, currency in use(shopStates.Currencies) do
                table.insert(terms, Dependencies.Information:GetAssetDisplayName(currency) or currency)
            end
            for _, item in use(shopStates.Items) do
                table.insert(terms, Dependencies.Information:GetAssetDisplayName(item.Name) or item.Name or "")
            end
            if key.DataKey == "EventShop" then
                for eventId, event in use(events) do
                    if use(event.ShopKey) == key.ShopKey or eventId == key.ShopKey then
                        table.insert(terms, use(event.DisplayName) or "")
                    end
                end
            end
            return table.concat(terms, " ")
        end)

        return id,
            {
                Id = id,
                DataKey = key.DataKey,
                ShopKey = key.ShopKey,
                Name = name,
                Family = family,
                ShopStates = shopStates,
                EventStates = eventStates,
                SearchText = searchText,
                Available = available,
                Favorited = scope:IsValid(scope:KeyOf(favorites, key.DataKey, key.ShopKey))
            }
    end)

    return entries
end

export type Entry = {
    Id: string,
    DataKey: string,
    ShopKey: string,
    Name: Fusion.UsedAs<string>,
    Family: string,
    ShopStates: ShopDataProcessor.State,
    EventStates: Fusion.UsedAs<EventProcessor.State?>,
    SearchText: Fusion.UsedAs<string>,
    Available: Fusion.UsedAs<boolean>,
    Favorited: Fusion.UsedAs<boolean>
}

return processor
