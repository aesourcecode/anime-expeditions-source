local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Utils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"))

local Category = {}

Category.CategoryInfo = {
    DisplayName = "Headliner Hunt",
    RequiredEvent = "HeadlinerHunt",
    HideFromMenu = true,
    DataRequired = true
}
Category.Parameters = {
    AllowedRarities = { Mythic = true, Secret = true },
    BaseRewards = { { Asset = "EventCoin", Amount = 40 } }
}

Category.Quests = {}

function Category.GetQuestType(unitName: string): ("Base" | "Evolve")?
    local Information = require(script:FindFirstAncestor("Information"))
    local unitInfo = Information.Units[unitName]
    if unitInfo.Hidden then
        return
    end

    local unitUpdate = unitInfo.Update or 0
    local currentUpdate = Information.Update or 0
    if currentUpdate - 1 >= unitUpdate then
        return
    end
    if unitUpdate > currentUpdate then
        return
    end

    local evolvedUnit = Information.Evolutions:GetFirstEvolvedUnit(unitName)
    if not Category.Parameters.AllowedRarities[unitInfo.Rarity] then
        if not evolvedUnit or unitInfo.Rarity == "Exclusive" then
            return
        end
    end

    local unevoUnit = Information.Evolutions:GetUnevolvedUnit(unitName)
    local evolvedUnits = unevoUnit and Information.Evolutions:GetEvolvedUnits(unevoUnit) or {}
    local isEvoQuest = unevoUnit ~= nil and #evolvedUnits == 1
    -- For UI sake, if unevo unit has multiple evolutions, list evo units separately
    if isEvoQuest then
        return "Evolve"
    end
    return "Base"
end

-- Generates quests based on the current update's new, non-exclusive units
function Category.UpdateQuests()
    local Information = require(script:FindFirstAncestor("Information"))
    local hasChanged = false

    for unitName, unitInfo in Information.Units do
        local questType = Category.GetQuestType(unitName)
        if not questType then
            continue
        end

        if not Category.Quests[unitName] then
            hasChanged = true
            Category.Quests[unitName] = {
                DisplayName = `{unitInfo.DisplayName} Obtainment`,
                Description = `Obtain ${unitName} during this update to earn extra bonus rewards!`,
                Rewards = Category.Parameters.BaseRewards,
                HeadlinerHuntQuestType = questType,

                Objectives = {
                    ObtainAsset = {
                        Type = "OwnAsset",
                        Description = `Obtain ${unitName}`,
                        AssetType = "Unit",
                        Goal = 1,

                        Conditions = {
                            { CheckType = "Equals", Value = unitName, ValueName = "Asset" }
                        }
                    }
                }
            }
        end
    end
    if hasChanged then
        Nodes.LOAD_QUEST_CATEGORY:FireSelf(script.Name, Category)
    end
end
Nodes.INFORMATION_LOADED:Connect(Utils:GetDeferredCallback(Category.UpdateQuests, 0.1))
Nodes.ASSET_INFO_LOADED:Connect(Utils:GetDeferredCallback(Category.UpdateQuests, 0.1))

return Category
