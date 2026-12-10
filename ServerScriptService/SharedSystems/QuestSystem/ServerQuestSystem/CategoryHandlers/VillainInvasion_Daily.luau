local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClass = require(ServerStorage.Modules.PlayerClass)

return function(playerClass: PlayerClass.Class, categoryData: Types.CategoryData)
    local categoryInfo = Information.Quests:GetCategoryInfo(script.Name)
    local categoryQuests = Information.Quests.Quests[script.Name] or {}
    local maxQuests = categoryInfo.MaxQuests or math.huge

    local questPool = TableUtils.Keys(categoryQuests)
    local questsToAdd = math.min(maxQuests, #questPool)

    for index = 1, questsToAdd do
        local randomQuest = table.remove(questPool, 1)
        local defaultData = Nodes.QUEST_GET_DEFAULT_DATA:InvokeSelf()
        categoryData.Quests[randomQuest] = defaultData
    end
    return categoryData
end
