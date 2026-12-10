local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(game.ServerStorage.Modules.PlayerClasses)

local function buildConditions(objectiveInfo: {}): {}
    local conditions = {}
    for _, condition in objectiveInfo.Conditions or {} do
        if condition.CheckType == "Equals" then
            conditions[condition.ValueName] = condition.Value
        end
    end
    return conditions
end

return function(context, player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Player Class not found"
    end

    local categoryData = playerClass:GetQuestCategoryData("BountyBoard")
    if not categoryData then
        return "Category not found in quest data"
    end

    for questName, questData in categoryData.Quests do
        if questData.Completed or questData.Claimed then
            continue
        end

        local objectives = Information.Quests:GetQuestObjectives("BountyBoard", questName)
        if not objectives then
            continue
        end

        for objectiveName, objectiveInfo in objectives do
            local conditions = buildConditions(objectiveInfo)
            Nodes.QUEST_INCREMENT_OBJECTIVE:FireSelf(player, objectiveInfo.Type, objectiveInfo.Goal or 1, conditions)
        end
    end

    return "success"
end
