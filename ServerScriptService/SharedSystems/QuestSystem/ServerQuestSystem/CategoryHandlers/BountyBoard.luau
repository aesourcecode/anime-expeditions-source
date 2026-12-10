local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local PlayerClass = require(ServerStorage.Modules.PlayerClass)
local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(Shared.Types)
local Information = require(Shared.Information)
local LootPlan = require(Shared.LootPlan)

local function getAllowedQuests(playerClass: PlayerClass.Class): { string }
    local quests = Information.Quests.Quests.BountyBoard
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

local function rollBounty(usedQuests: {}, allowedQuests: {}): string?
    local categoryInfo = Information.Quests:GetCategoryInfo("BountyBoard")
    local pool = Information.Quests.Quests["BountyBoard"]

    local lootPlan = LootPlan.newSingle()
    for rarity, info in categoryInfo.Rarities do
        lootPlan:AddLoot(rarity, info.Weight)
    end

    local rarity = lootPlan:GetRandomLoot()
    local candidates = {}

    for _, questName in allowedQuests do
        local questInfo = pool[questName]
        if questInfo.Rarity == rarity and not usedQuests[questName] then
            table.insert(candidates, questName)
        end
    end

    if #candidates == 0 then
        for _, questName in allowedQuests do
            if not usedQuests[questName] then
                table.insert(candidates, questName)
            end
        end
    end

    return #candidates > 0 and candidates[math.random(1, #candidates)]
end

return function(playerClass: PlayerClass.Class, categoryData: Types.CategoryData)
    local categoryInfo = Information.Quests:GetCategoryInfo("BountyBoard")
    local maxQuests = categoryInfo.MaxQuests or 5

    categoryData.Quests = categoryData.Quests or {}
    categoryData.QuestOrder = categoryData.QuestOrder or {}
    categoryData.ClaimedAmount = 0

    local questOrder = categoryData.QuestOrder
    local usedQuests = {}

    for index = 1, maxQuests do
        local questName = questOrder[index]
        local questData = questName and categoryData.Quests[questName]

        if questData and not questData.Claimed then
            usedQuests[questName] = true
        else
            if questName then
                categoryData.Quests[questName] = nil
            end
            questOrder[index] = false
        end
    end

    local allowedQuests = getAllowedQuests(playerClass)
    for index = 1, maxQuests do
        if questOrder[index] == false then
            local newQuestName = rollBounty(usedQuests, allowedQuests)
            if newQuestName then
                usedQuests[newQuestName] = true
                categoryData.Quests[newQuestName] = Nodes.QUEST_GET_DEFAULT_DATA:InvokeSelf()
                questOrder[index] = newQuestName
            end
        end
    end

    -- Cleanup any quests not in quest order
    for questName, questData in categoryData.Quests do
        if not table.find(questOrder, questName) then
            categoryData.Quests[questName] = nil
        end
    end

    warn(categoryData, os.time(), categoryData.ResetKey)

    return categoryData
end
