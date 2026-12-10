local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(game.ServerStorage.Modules.PlayerClasses)

local function setState(playerClass: PlayerClasses.Class, category: string, quest: string, state: string)
    local objectivesData = playerClass:Get({ "QuestData", category, "Quests", quest, "ObjectiveProgress" }) or {}
    local objectives = Information.Quests:GetQuestObjectives(category, quest)

    if state == "Completed" or state == "Claimed" then
        for objectiveName, objectiveInfo in objectives do
            playerClass:ReconcileSet(
                { "QuestData", category, "Quests", quest, "ObjectiveProgress", objectiveName },
                objectiveInfo.Goal or 1
            )
        end
        playerClass:Set({ "QuestData", category, "Quests", quest, "Completed" }, true)
        playerClass:Set({ "QuestData", category, "Quests", quest, "Claimed" }, if state == "Claimed" then true else nil)
        playerClass:Set(
            { "QuestData", category, "Quests", quest, "ClaimedAt" },
            if state == "Claimed" then os.time() else nil
        )
    elseif state == "Reset" then
        local defaultQuestData = Nodes.QUEST_GET_DEFAULT_DATA:InvokeSelf()
        playerClass:ReconcileSet({ "QuestData", category, "Quests", quest }, defaultQuestData)
    end
end

return function(context, player, values, state)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Player Class not found"
    end

    local category = values[1]
    local quest = values[2]
    local rawValue = values[3]
    if not category and not quest then
        return "Unable to find quest"
    end

    if quest then
        setState(playerClass, category, quest, state)
    else
        local quests = Information.Quests.Quests[category]
        if not quests then
            return "Unable to find category"
        end

        for questName in quests do
            setState(playerClass, category, questName, state)
        end
    end
    return `{rawValue} set to {state}`
end
