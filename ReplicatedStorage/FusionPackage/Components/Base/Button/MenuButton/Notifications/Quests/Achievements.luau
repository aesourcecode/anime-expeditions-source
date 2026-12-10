local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local achievementCategories = scope:Computed(function(use, scope: typeof(scope))
        local Quests = use(Dependencies.Quests) or {}
        local categories = Quests.Categories or {}
        local output = {}

        for category, categoryInfo in categories do
            if categoryInfo.IsAchievement then
                table.insert(output, category)
            end
        end
        table.sort(output)
        return output
    end)
    local categoryClaimableStates = scope:ForPairs(
        scope:StableKeys(achievementCategories),
        function(use, scope: typeof(scope), index: number)
            local category = scope:KeyOf(achievementCategories, index)
            local categoryStates = scope:QuestCategoryProcessor({
                Category = category
            })

            return category,
                scope:Or(
                    categoryStates.HasClaimableQuests,
                    scope:And(
                        scope:IsFilled(categoryStates.Rewards),
                        categoryStates.Completed,
                        scope:Not(categoryStates.Claimed)
                    )
                )
        end
    )

    return scope:Computed(function(use, scope: typeof(scope))
        local categoryClaimableStates = use(categoryClaimableStates)

        for _, isClaimable in categoryClaimableStates do
            local isClaimable = use(isClaimable)
            if isClaimable then
                return true
            end
        end
        return false
    end)
end
