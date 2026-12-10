-- Live event contract. Presentation state and preview fixtures remain outside this
-- adapter.
local Package = script:FindFirstAncestor("FusionPackage")
local AssetCount = require(Package.Components.Processors.Asset.AssetCount)
local Dependencies = require(Package.Dependencies)
local EventProcessor = require(Package.Components.Processors.Event)
local Fusion = require("@packages/Fusion")
local QuestData = require(Package.Components.Processors.QuestData)
local ShopData = require(Package.Components.Processors.ShopData)
local State = require(Package.State)

export type Properties = {
    EventStates: any?,
    CapsuleAmount: Fusion.UsedAs<number>?,
    EvolutionRequirementStates: any?,
    StoneQuestStates: any?,
    [any]: any
}

return function(parentScope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(parentScope, Fusion, State)
    local eventStates = props.EventStates or EventProcessor(scope, { EventId = "KaijuEvent" })
    local info = eventStates.Info
    local config = Fusion.peek(info) or {}
    local menu = config.MenuConfig or {}
    local assets = menu.Assets or {}
    local capsule = assets.Capsule or "KaijuCapsule"
    local result = assets.Duo or "EdwardAlphonseEVO"
    -- Event shops share one replica; the event key selects its nested shop.
    local shopStates = ShopData(scope, { DataKey = "EventShop", ShopKey = eventStates.ShopKey })
    if props.Preview then
        local nativeShop = shopStates
        shopStates = table.clone(nativeShop)
        shopStates.PurchaseHistory = scope:Value({})
        shopStates.PlayerResetKey = scope:Value(nil)
        shopStates.ShopResetKey = scope:Value(nil)
        shopStates.Items = scope:Computed(function(use)
            local items = use(nativeShop.Items)
            if items and next(items) then
                return items
            end
            local eventShops = Dependencies.Information.Shops.EventShop or {}
            local definition = eventShops[use(eventStates.ShopKey)] or {}
            return definition.Items or {}
        end)
    end

    local function assetInfo(name)
        return scope:Computed(function(use)
            local current = use(Dependencies.Assets) or {}
            return current[name] or Dependencies.Information.Assets[name]
        end)
    end
    local capsuleInfo = assetInfo(capsule)
    local currency = scope:Computed(function(use)
        return use(shopStates.Currency) or "KaijuEventCurrency"
    end)
    local currencyInfo = scope:Computed(function(use)
        local current = use(Dependencies.Assets) or {}
        local name = use(currency)
        return current[name] or Dependencies.Information.Assets[name]
    end)
    local recipe = scope:Computed(function(use)
        local synced = use(Dependencies.Evolutions) or {}
        return synced[result] or Dependencies.Information.Evolutions:GetRecipe(result)
    end)

    return {
        EventStates = eventStates,
        Kafka = (menu.PreviewModels or {}).Kafka or "Kafka",
        Shopkeeper = (menu.PreviewModels or {}).Shopkeeper or "Sabo",
        Edward = assets.Edward or "Edward",
        Alphonse = assets.Alphonse or "Alphonse",
        Result = result,
        Capsule = capsule,
        CapsuleInfo = capsuleInfo,
        CapsuleAmount = props.CapsuleAmount or AssetCount(scope, { Asset = capsule }),
        CapsuleRewards = scope:Computed(function(use)
            local info = use(capsuleInfo)
            return info and info.Rewards or {}
        end),
        Currency = currency,
        CurrencyInfo = currencyInfo,
        CurrencyAmount = if props.Preview then scope:Value(25000) else AssetCount(scope, { Asset = currency }),
        CurrencyName = scope:Computed(function(use)
            local record = use(currencyInfo)
            return record and record.DisplayName or use(currency)
        end),
        EvolutionRecipe = recipe,
        EvolutionRequirements = scope:Computed(function(use)
            local current = use(recipe)
            return current and current.Requirements or {}
        end),
        EvolutionRequirementStates = props.EvolutionRequirementStates,
        EvolutionQuestCategories = menu.EvolutionQuestCategories or { "IneptStone" },
        StoneQuestStates = props.StoneQuestStates or QuestData(scope, {
            Category = "IneptStone",
            Quest = "Charge"
        }),
        QuestCategories = eventStates.QuestCategories,
        ShopStates = shopStates,
        MapPreview = eventStates.Map and eventStates.Map.PreviewImage
    }
end
