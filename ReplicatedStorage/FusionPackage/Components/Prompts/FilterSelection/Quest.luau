local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local innerScope = Fusion.innerScope

local Components = {}

type Properties = {
    QuestArray: Fusion.UsedAs<{ Types.QuestArrayEntry }>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local questCategories = scope:Computed(function(use, scope: typeof(scope))
        local questArray = use(props.QuestArray) or {}
        local categories, displayNames = {}, {}

        for _, questEntry: Types.QuestArrayEntry in questArray do
            local category = questEntry.Category
            local categoryInfo = Dependencies.Information.Quests:GetCategoryInfo(category) or {}
            local displayName = categoryInfo.DisplayName or category

            if not table.find(categories, questEntry.Category) then
                table.insert(categories, questEntry.Category)
                displayNames[category] = displayName
            end
        end
        return {
            Values = categories,
            DisplayNames = displayNames
        }
    end)
    local trialUnits = scope:Computed(function(use, scope: typeof(scope))
        local questArray = use(props.QuestArray) or {}
        local output = {}

        for _, questEntry: Types.QuestArrayEntry in questArray do
            local questId = questEntry.Quest
            local assetInfo = Dependencies.Information:GetAsset(questId) or {}
            if assetInfo.Type ~= "Unit" then
                continue
            end

            output[questId] = { Asset = questId }
        end
        return output
    end)

    return {
        Category = {
            DisplayName = "Quest Category",
            Values = scope:KeyOf(questCategories, "Values"),
            DisplayNames = scope:KeyOf(questCategories, "DisplayNames"),
            MaxSelections = math.huge,
            LayoutOrder = 1
        },
        Quest = {
            DisplayName = "Unit Quest",
            Values = trialUnits,
            Type = "AssetSelection",
            LayoutOrder = 2
        }
    }
end
