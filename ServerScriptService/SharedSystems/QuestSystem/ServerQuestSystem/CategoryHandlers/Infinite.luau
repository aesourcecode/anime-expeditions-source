local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local PlayerClass = require(ServerStorage.Modules.PlayerClass)
local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(Shared.Types)
local Information = require(Shared.Information)

local function getAllowedQuests(playerClass: PlayerClass.Class): { string }
    local quests = Information.Quests.Quests.Infinite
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
    local categoryInfo = Information.Quests:GetCategoryInfo("Infinite")
    local maxQuests = categoryInfo.MaxQuests or math.huge

    local random = Random.new()
    local storyMaps = Information.Maps:GetOrderedMaps("Story")

    -- Only allow unlocked Infinite maps (but keep minimum for maxQuests)
    for index = #storyMaps, maxQuests + 1, -1 do
        local mapName = storyMaps[index]

        if not playerClass:HasMapUnlocked("Infinite", mapName) then
            table.remove(storyMaps, index)
        end
    end
    random:Shuffle(storyMaps)

    for mapIndex = 1, maxQuests do
        local mapName = table.remove(storyMaps, 1)

        for questIndex = 1, #categoryInfo.Waves do
            local defaultData = Nodes.QUEST_GET_DEFAULT_DATA:InvokeSelf()
            categoryData.Quests[mapName .. questIndex] = defaultData
        end
    end
    return categoryData
end
