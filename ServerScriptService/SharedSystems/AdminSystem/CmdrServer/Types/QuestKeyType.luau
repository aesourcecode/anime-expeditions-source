local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

local typeDefinition = {
    Transform = function(rawValue)
        local values = string.split(rawValue, "_")
        local categoryDisplayName, questDisplayName = values[1], values[2]
        local targetCategory, targetQuest

        if Information.Quests.Categories[categoryDisplayName] then
            targetCategory = categoryDisplayName
        else
            for category, categoryInfo in Information.Quests.Categories do
                if categoryInfo.DisplayName == categoryDisplayName then
                    targetCategory = category
                end
            end
        end

        if questDisplayName then
            local categoryQuests = Information.Quests.Quests[targetCategory] or {}
            if categoryQuests[questDisplayName] then
                targetQuest = questDisplayName
            else
                for quest, questInfo in categoryQuests do
                    if questInfo.DisplayName == questDisplayName then
                        targetQuest = quest
                    end
                end
            end
        else
            targetQuest = false
        end
        return { targetCategory, targetQuest, rawValue }
    end,
    Validate = function(values)
        local category = values[1]
        local quest = values[2]

        if not category then
            return false, "Invalid category"
        end
        if quest == nil then
            return false, "Invalid quest"
        end
        return true
    end,
    Autocomplete = function(values)
        local rawValue = values[3]
        local lower = string.lower(rawValue)
        local values = {}

        for category, categoryQuests in Information.Quests.Quests do
            local categoryDisplayName = Information.Quests.Categories[category].DisplayName or category

            if string.find(string.lower(categoryDisplayName), lower) then
                table.insert(values, categoryDisplayName)
            end

            for questId, questInfo in categoryQuests do
                local questKey = `{categoryDisplayName}_{questInfo.DisplayName or questId}`

                if string.find(string.lower(questKey), lower) then
                    table.insert(values, questKey)
                end
            end
        end
        table.sort(values)
        return values
    end
}

return function(registry)
    registry:RegisterType("questKey", typeDefinition)
end
