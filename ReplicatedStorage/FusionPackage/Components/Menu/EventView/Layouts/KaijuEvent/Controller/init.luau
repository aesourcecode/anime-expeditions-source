local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)

local innerScope = Fusion.innerScope

local Components = {
    ShopData = require(Package.Components.Processors.ShopData),
    QuestCategory = require(Package.Components.Processors.QuestCategory),
    AssetCount = require(Package.Components.Processors.Asset.AssetCount),
    CollectionRequirements = require(script.CollectionRequirements)
}

return function(scope, eventStates)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local config = scope:TKeyOf(eventStates.Info, { "MenuConfig" }, {})
    local shop = scope:ShopData({
        DataKey = "EventShop",
        ShopKey = eventStates.ShopKey
    })

    local function assetInfo(use, asset)
        if not asset then
            return nil
        end

        return (use(Dependencies.Assets) or {})[asset] or Dependencies.Information.Assets[asset]
    end
    local capsule = scope:Computed(function(use)
        local configured = (use(config).Assets or {}).Capsule
        if configured then
            return configured
        end
        for _, item in use(shop.Items) do
            local info = assetInfo(use, item.Name)
            if info and info.SubType == "Lootbox" then
                return item.Name
            end
        end
    end)
    local capsuleInfo = scope:Computed(function(use)
        return assetInfo(use, use(capsule))
    end)
    local recipe = scope:Computed(function(use)
        local duo = (use(config).Assets or {}).Duo
        local evolutions = use(Dependencies.Evolutions)
        local recipes = evolutions and evolutions.Recipes or Dependencies.Information.Evolutions.Recipes
        return duo and recipes[duo]
    end)
    local collection = scope:CollectionRequirements({
        Recipe = recipe,
        ConfigAssets = scope:TKeyOf(config, { "Assets" }, {})
    })
    local requirements = collection.Requirements
    local ownedRequirements = collection.OwnedRequirements
    local evolutionCategories = scope:TKeyOf(config, { "EvolutionQuestCategories" }, {})
    local categories = scope:Computed(function(use)
        local output = {}
        local evolution = use(evolutionCategories)

        local function add(category)
            if not table.find(output, category) and not table.find(evolution, category) then
                table.insert(output, category)
            end
        end
        for _, category in use(eventStates.QuestCategories) or {} do
            add(category)
        end
        for category, info in (use(Dependencies.Quests) or {}).Categories or {} do
            if info.RequiredEvent == use(eventStates.EventId) then
                add(category)
            end
        end
        table.sort(output)

        return output
    end)
    local missions = scope:QuestCategory({
        Categories = categories
    })

    local evolution = scope:QuestCategory({
        Categories = evolutionCategories
    })

    local missionType = scope:Value("Repeatable")
    local filteredMissions = scope:Computed(function(use)
        local output = {}
        local definitions = (use(Dependencies.Quests) or {}).Categories or {}
        for _, entry in use(missions.QuestArray) do
            local category = definitions[entry.Category] or {}
            local reset = category.ResetTime or 0
            local kind = category.MissionType
                or (
                    if reset >= 604800
                        then "Weekly"
                        elseif reset > 0 then "Daily"
                        elseif entry.Info.Repeatable then "Repeatable"
                        else "Event"
                )
            if kind == use(missionType) then
                table.insert(output, entry)
            end
        end

        return output
    end)
    local previewAssets, previewModels = {}, {}
    for _, key in { "Kafka", "Edward", "Alphonse", "Duo", "EdwardItem", "AlphonseItem" } do
        previewAssets[key] =
            scope:Fallback(scope:TKeyOf(config, { "Assets", key }), scope:TKeyOf(config, { "PreviewModels", key }))
        previewModels[key] = scope:Fallback(previewAssets[key], scope:TKeyOf(config, { "PreviewModels", key }))
    end

    return {
        PreviewAssets = previewAssets,
        PreviewModels = previewModels,
        Currency = scope:KeyOf(shop.Currencies, 1),
        Config = config,
        Shop = shop,
        ExchangeSection = scope:Value("Shop"),
        Capsule = capsule,
        CapsuleInfo = capsuleInfo,
        CapsuleCount = scope:AssetCount({
            Asset = capsule
        }),
        Requirements = requirements,
        OwnedRequirements = ownedRequirements,
        Missions = missions,
        MissionType = missionType,
        FilteredMissions = filteredMissions,
        Evolution = evolution,
        EvolutionCategories = evolutionCategories
    }
end
