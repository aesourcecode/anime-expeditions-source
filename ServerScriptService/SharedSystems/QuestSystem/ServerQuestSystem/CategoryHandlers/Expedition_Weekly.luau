local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local PlayerClass = require(ServerStorage.Modules.PlayerClass)
local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(Shared.Types)
local Information = require(Shared.Information)

local function getAllowedQuests(playerClass: PlayerClass.Class): { string }
    local quests = Information.Quests.Quests.Expedition_Weekly
    local output = {}

    for questName, questInfo in quests do
        if questInfo.Special then
            continue
        end
        if questInfo.MinimumLevel and playerClass:GetPlayerLevel() < questInfo.MinimumLevel then
            continue
        end
        table.insert(output, questName)
    end
    return output
end

return function(playerClass: PlayerClass.Class, categoryData: Types.CategoryData)
    local categoryInfo = Information.Quests:GetCategoryInfo("Expedition_Weekly")
    local maxQuests = categoryInfo.MaxQuests or math.huge

    local random = Random.new()
    local allowedQuests = getAllowedQuests(playerClass)
    random:Shuffle(allowedQuests)

    local questsToAdd = math.min(maxQuests, #allowedQuests)
    for index = 1, questsToAdd do
        local randomQuest = table.remove(allowedQuests, 1)
        local defaultData = Nodes.QUEST_GET_DEFAULT_DATA:InvokeSelf()
        defaultData.LayoutOrder = index
        categoryData.Quests[randomQuest] = defaultData
    end

    if math.isfinite(questsToAdd) then
        categoryData.Quests.CompleteAll = Nodes.QUEST_GET_DEFAULT_DATA:InvokeSelf()
    end
    return categoryData
end
