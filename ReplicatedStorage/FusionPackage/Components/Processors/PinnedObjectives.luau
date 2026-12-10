local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local Dependencies = require(Package.Dependencies)
local EventInfoProcessor = require(Package.Components.Processors.Event.EventInfo)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

export type Properties = {
    PlayerSource: any?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, { EventInfoProcessor = EventInfoProcessor })
    local playerSource = props.PlayerSource or ClientData.Player
    local player = playerSource:View(scope)
    local serverTime = scope:ServerTime()

    -- Membership and the two pin fields are independent of objective progress.
    -- Availability reads definitions and event schedules only; no objective-progress,
    -- searcher, inventory, or full PlayerData subscriptions.
    local categories = scope:ForPairs(player:Keys({ "QuestData" }), function(use, scope, category)
        local categoryView = playerSource:View(scope, { "QuestData", category, "Quests" })
        local categoryInfo = scope:KeyOf(Dependencies.Quests, "Categories", category)
        local categoryQuests = scope:KeyOf(Dependencies.Quests, "Quests", category)
        local requiredEvent = scope:KeyOf(categoryInfo, "RequiredEvent")
        local eventInfo = scope:EventInfoProcessor(requiredEvent)
        local categoryAvailable = scope:Computed(function(use)
            if not use(categoryInfo) then
                return false
            end
            if not use(requiredEvent) then
                return true
            end
            local info = use(eventInfo) or {}
            return info.IsActive and info:IsActive(use(serverTime), use(Dependencies.Information.Update)) == true
        end)
        return category,
            scope:ForPairs(categoryView:Keys(), function(use, scope, quest)
                local view = playerSource:View(scope, { "QuestData", category, "Quests", quest })
                local questInfo = scope:KeyOf(categoryQuests, quest)
                local pinTime = view:Select({ "Pinned", "Claimed" }, function(pinned, claimed)
                    return if type(pinned) == "number" and not claimed then pinned else nil
                end)
                return quest,
                    scope:Computed(function(use)
                        local time = use(pinTime)
                        if not time or not use(categoryAvailable) or not use(questInfo) then
                            return nil
                        end
                        return { Category = category, Quest = quest, PinnedAt = time }
                    end)
            end)
    end)
    local quests = scope:Computed(function(use)
        local output = {}
        for category, categoryQuests in use(categories) do
            for quest, entry in use(categoryQuests) do
                local record = use(entry)
                if record then
                    output[`{#category}:{category}:{quest}`] = record
                end
            end
        end
        return output
    end)

    local recipes = scope:ForPairs(player:Keys({ "PinnedRecipes" }), function(use, scope, key)
        local view = playerSource:View(scope, { "PinnedRecipes", key })
        local record = view:Select({
            "Kind",
            "Asset",
            "CraftingStation",
            "RecipeIndex",
            "UnitID",
            "Amount",
            "PinnedAt"
        }, function(kind, asset, station, index, unitId, amount, pinnedAt)
            return table.freeze({
                Kind = kind,
                Asset = asset,
                CraftingStation = station,
                RecipeIndex = index,
                UnitID = unitId,
                Amount = amount,
                PinnedAt = pinnedAt
            })
        end, function(a, b)
            for field, value in a do
                if b[field] ~= value then
                    return false
                end
            end
            for field, value in b do
                if a[field] ~= value then
                    return false
                end
            end
            return true
        end)
        return key, record
    end)

    return { Quests = quests, Recipes = recipes }
end
