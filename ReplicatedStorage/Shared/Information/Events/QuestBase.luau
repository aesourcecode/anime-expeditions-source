local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local QuestsModule = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"):WaitForChild("Quests")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local BaseEvent = require(script.Parent.Base)
local _isRunning = RunService:IsRunning()

local Event = table.clone(BaseEvent)

function Event:GetPlayerQuestData(playerData: {}?)
    local playerData = playerData or {}
    local questData = playerData.QuestData or {}
    local questCategories = self.QuestCategories or {}
    local questCategory = questCategories[1]
    local categoryData = questData[questCategory] or {}
    return categoryData.Quests or {}
end

function Event:GetEventQuests()
    local Quests = require(QuestsModule)
    local questCategories = self.QuestCategories or {}
    local questCategory = questCategories[1]
    return Quests.Quests[questCategory] or {}
end

function Event:GetEventQuestCategoryInfo()
    local Quests = require(QuestsModule)
    local questCategories = self.QuestCategories or {}
    local questCategory = questCategories[1]
    return Quests.Categories[questCategory] or {}
end

function Event:GetProgress(playerData: {}?): number
    local playerQuests = self:GetPlayerQuestData(playerData)
    local eventQuests = self:GetEventQuests()
    local progress = 0

    for questId, questInfo in eventQuests do
        local questData = playerQuests[questId]
        if not questData then
            continue
        end

        if questData.Claimed then
            progress += 1
        end
    end
    return progress
end

function Event:GetMaxProgress(playerData: {}?): number
    if not self.MaxProgress then
        local eventQuests = self:GetEventQuests()
        local count = 0

        for _ in eventQuests do
            count += 1
        end
        return count
    end
    return self.MaxProgress
end

function Event:GetRewardPreview(playerData: {}?): {}
    local baseRewards = BaseEvent.GetRewardPreview(self, playerData) or {}
    local eventQuests = self:GetEventQuests()
    local rewardDict = {}
    local rewards = {}

    for questId, questInfo in eventQuests do
        local rewards = questInfo.Rewards or {}

        for _, rewardEntry in rewards do
            rewardDict[rewardEntry.Asset] = true
        end
    end
    for assetName in rewardDict do
        table.insert(rewards, { Asset = assetName })
    end
    return TableUtils.Extend(baseRewards, rewards)
end

function Event:HasNotification(playerData: {}?): boolean
    local playerQuests = self:GetPlayerQuestData(playerData)
    local eventQuests = self:GetEventQuests()

    for questId, questData in playerQuests do
        if questData.Completed and not questData.Claimed then
            -- Only show notification for available quests
            local questInfo = eventQuests[questId] or {}
            local prerequisites = questInfo.Prerequisites or {}
            local hasPrerequisites = true

            for _, requiredQuestId in prerequisites do
                local requiredQuestData = playerQuests[requiredQuestId] or {}
                if not requiredQuestData.Claimed then
                    hasPrerequisites = false
                    break
                end
            end
            if hasPrerequisites then
                return true
            end
        end
    end
    return false
end

return Event
