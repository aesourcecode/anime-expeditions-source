local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local innerScope = Fusion.innerScope

local Components = {
    QuestInfoProcessor = require(Package.Components.Processors.QuestInfo),
    QuestSearcher = require(Package.Components.Processors.Searchers.Quests),
    AssetFilter = require(Package.Components.Processors.Filters.Assets)
}

export type Properties = {
    Category: Fusion.UsedAs<string?>,
    Categories: Fusion.UsedAs<{ string }>?,
    SearchText: Fusion.UsedAs<string>?,
    Filters: Fusion.UsedAs<{}>?,
    Pinned: Fusion.UsedAs<boolean>?,
    Completed: Fusion.UsedAs<boolean>?,
    Claimed: Fusion.UsedAs<boolean>?,
    Menu: Fusion.UsedAs<boolean>?,
    Unsorted: Fusion.UsedAs<boolean>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local categoryInfo = scope:KeyOf(Dependencies.Quests, "Categories", props.Category)
    local categoryData = scope:KeyOf(Dependencies.QuestData, props.Category)

    local categories = scope:Fallback(
        props.Categories,
        scope:Computed(function(use, scope: typeof(scope))
            local category = use(props.Category)
            if category == "All" then
                local Quests = use(Dependencies.Quests) or {}
                local isMenu = use(props.Menu)

                local output = { "Daily", "Weekly", "Story", "Unit", "Expedition_Weekly" }

                for category, categoryInfo in Quests.Categories do
                    if table.find(output, category) then
                        continue
                    end
                    if categoryInfo.HideFromMenu and isMenu then
                        continue
                    end

                    table.insert(output, category)
                end
                return output
            elseif category == "Daily" then
                return { "Daily", "Infinite" }
            end
            return { category }
        end)
    )

    local questArray = scope:Computed(function(use, scope: typeof(scope))
        local Quests = use(Dependencies.Quests) or {}

        local playerQuestData = use(Dependencies.QuestData) or {}
        local categories = use(categories) or {}
        local pinnedOnly = use(props.Pinned)
        local completedOnly = use(props.Completed)
        local claimedOnly = use(props.Completed)
        local isUnsorted = use(props.Unsorted)
        local output = {}

        for _, category: string in categories do
            local categoryData = use(playerQuestData[category]) or {}
            local categoryQuestData = use(categoryData.Quests) or {}

            local categoryQuests = Quests.Quests[category] or {}
            local categoryInfo = Quests.Categories[category] or {}

            for questName: string, questInfo: Types.QuestInfo in categoryQuests do
                local questData: Types.QuestData = use(categoryQuestData[questName])
                if categoryInfo.DataRequired and not questData then
                    continue
                end

                local isPinned: boolean = questData and type(questData.Pinned) == "number" or false
                if pinnedOnly ~= nil and isPinned ~= pinnedOnly then
                    continue
                end

                local isCompleted: boolean = questData and questData.Completed or false
                if completedOnly ~= nil and isCompleted ~= completedOnly then
                    continue
                end

                local isClaimed: boolean = questData and questData.Claimed or false
                if claimedOnly ~= nil and isClaimed ~= claimedOnly then
                    continue
                end

                local isLocked = false
                for _, requiredQuest in questInfo.Prerequisites or {} do
                    local requiredData = use(categoryQuestData[requiredQuest]) or {}
                    if not use(requiredData.Claimed) then
                        isLocked = true
                        break
                    end
                end
                local isClaimable = questInfo.ClaimAllowed ~= false and isCompleted and not isClaimed and not isLocked

                table.insert(output, {
                    Category = category,
                    Quest = questName,
                    Claimable = isClaimable,
                    Completed = isCompleted,
                    Claimed = isClaimed,
                    Info = questInfo,
                    Data = questData
                })
            end
        end
        table.sort(output, function(a, b)
            local categoryA, questA = a.Category, a.Quest
            local categoryB, questB = b.Category, b.Quest

            local questDataA = a.Data or {}
            local questDataB = b.Data or {}

            if not isUnsorted then
                local isClaimedA = questDataA.Claimed or false
                local isClaimedB = questDataB.Claimed or false
                if isClaimedA ~= isClaimedB then
                    return isClaimedA == false
                end

                local isCompletedA = questDataA.Completed or false
                local isCompletedB = questDataB.Completed or false
                if isCompletedA ~= isCompletedB then
                    return isCompletedA == true
                end

                local pinTimeA = questDataA.Pinned or math.huge
                local pinTimeB = questDataB.Pinned or math.huge
                if pinTimeA ~= pinTimeB then
                    return pinTimeA < pinTimeB
                end

                local categoryInfoA = Quests.Categories[categoryA] or {}
                local categoryInfoB = Quests.Categories[categoryB] or {}
                local categoryOrderA = categoryInfoA.LayoutOrder or 1
                local categoryOrderB = categoryInfoB.LayoutOrder or 1

                if categoryOrderA ~= categoryOrderB then
                    return categoryOrderA < categoryOrderB
                end
                if categoryA ~= categoryB then
                    return table.find(categories, categoryA) < table.find(categories, categoryB)
                end
            end

            local dataOrderA = questDataA.LayoutOrder or 1
            local dataOrderB = questDataB.LayoutOrder or 1
            if dataOrderA ~= dataOrderB then
                return dataOrderA < dataOrderB
            end

            local infoA, infoB = a.Info, b.Info
            local orderA = infoA.LayoutOrder or 1
            local orderB = infoB.LayoutOrder or 1

            if orderA ~= orderB then
                return orderA < orderB
            end
            return questA < questB
        end)
        return output
    end)
    local filteredQuests = scope:AssetFilter({
        Assets = questArray,
        Info = questArray,
        Filters = props.Filters
    })
    local searchedQuests = scope:QuestSearcher({
        QuestArray = filteredQuests,
        Text = props.SearchText
    })
    local questCount = scope:Length(searchedQuests)
    local claimableCount = scope:Computed(function(use, scope: typeof(scope))
        local searchedQuests = use(searchedQuests)
        local count = 0

        for _, questValues in searchedQuests do
            local isClaimable = questValues.Claimable
            if isClaimable then
                count += 1
            end
        end
        return count
    end)
    local completedCount = scope:Computed(function(use, scope: typeof(scope))
        local searchedQuests = use(searchedQuests)
        local count = 0

        for _, questValues in searchedQuests do
            local isCompleted = questValues.Completed
            if isCompleted then
                count += 1
            end
        end
        return count
    end)
    local hasClaimableQuests = scope:Computed(function(use, scope: typeof(scope))
        local searchedQuests = use(searchedQuests)

        for _, questValues in searchedQuests do
            local isClaimable = questValues.Claimable
            if isClaimable then
                return true
            end
        end
        return false
    end)

    return {
        Category = props.Category,
        Data = categoryData,
        Categories = categories,
        CategoryInfo = categoryInfo,
        CategoryQuests = scope:KeyOf(Dependencies.Quests, "Quests", props.Category),

        QuestCount = questCount,
        QuestArray = searchedQuests,
        UnfilteredQuestArray = questArray,

        ClaimableCount = claimableCount,
        HasClaimableQuests = hasClaimableQuests,
        CompletedCount = completedCount,
        Completed = scope:KeyOf(categoryData, "Completed"),
        Claimed = scope:KeyOf(categoryData, "Claimed"),

        Gradient = scope:Fallback(
            scope:KeyOf(categoryInfo, "Gradient"),
            scope:Switch(props.Category)(Constants.QuestGradients)
        ),
        DisplayName = scope:Fallback(scope:KeyOf(categoryInfo, "DisplayName"), props.Category),
        PinDisabled = scope:KeyOf(categoryInfo, "PinDisabled"),
        Rewards = scope:KeyOf(categoryInfo, "Rewards")
    }
end

export type State = typeof(processor())
return processor
