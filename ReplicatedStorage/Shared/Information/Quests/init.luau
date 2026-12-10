local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Utils = require(Shared:WaitForChild("Utils"))

export type QuestCategory = {
    DisplayName: string?,
    Repeatable: boolean?,
    DataRequired: boolean?,
    ResetTime: boolean?,

    RequiredEvent: string?,
    HideFromMenu: boolean?,
    LockedPins: boolean?
}

local QuestsInfo = {}
QuestsInfo.Categories = {} :: { [string]: QuestCategory }
QuestsInfo.Quests = {}
QuestsInfo.QuestsWithObjective = {}
QuestsInfo.BattlepassExpPerQuest = 5
QuestsInfo.AllowedMapQuestGamemodes = { "Story", "Mastery", "Infinite", "Raid" }

function QuestsInfo:GetBattlepassExp(category: string, questName: string): number
    return 10
end

function QuestsInfo:GetCategoryResetKey(category: string, now: number?): number
    local info = self:GetCategoryInfo(category)
    if not info.ResetTime then
        return
    end

    local now: number = now or os.time()
    return now - (now % info.ResetTime)
end

function QuestsInfo:GetNextResetTime(category: string): number?
    local info = self:GetCategoryInfo(category)
    if not info.ResetTime then
        return
    end

    local currentResetKey = self:GetCategoryResetKey(category)
    return currentResetKey + info.ResetTime
end

function QuestsInfo:GetCategoryInfo(category: string): QuestCategory?
    return self.Categories[category]
end

function QuestsInfo:GetQuestInfo(category: string, questName: string): {}
    return self.Quests[category] and self.Quests[category][questName]
end

function QuestsInfo:GetQuestObjectives(category: string, questName: string): {}
    return self:GetQuestInfo(category, questName).Objectives
end

function QuestsInfo:GetObjectiveGoal(category: string, questName: string, objective: string): number
    local quest = self:GetQuestInfo(category, questName)
    local objectives = quest.Objectives
    return objectives[objective].Goal
end

function QuestsInfo:ConvertQuestsToObjectives(questList: {}, categoryName: string)
    for questName, questInfo in questList do
        if not questInfo.Objectives then
            continue
        end

        for objectiveName, objectiveInfo in questInfo.Objectives do
            local path = { objectiveInfo.Type, categoryName, questName, objectiveName }
            Utils:ReconcileSet(QuestsInfo.QuestsWithObjective, path, objectiveInfo)
        end
        Nodes.QUEST_LOADED:FireSelf(questName, questInfo, categoryName)
    end
end

function QuestsInfo:LoadCategory(categoryName: string, categoryData: { any })
    QuestsInfo.Categories[categoryName] = categoryData.CategoryInfo
    QuestsInfo.Quests[categoryName] = categoryData.Quests

    QuestsInfo:ConvertQuestsToObjectives(categoryData.Quests, categoryName)
    Nodes.QUEST_CATEGORY_LOADED:FireSelf(categoryName, categoryData.Quests, categoryData.CategoryInfo, categoryData)
end

function QuestsInfo:LoadCategoryModule(categoryModule: ModuleScript)
    local success, result = pcall(require, categoryModule)
    if not success then
        warn(result)
        return
    end
    QuestsInfo:LoadCategory(categoryModule.Name, result)
end

function QuestsInfo:UnloadCategory(category: string)
    local categoryInfo = QuestsInfo:GetCategoryInfo(category)
    if not categoryInfo then
        return
    end

    local categoryQuests = QuestsInfo.Quests[category]
    local uniqueQuestTypes = {}

    for questName, questInfo in categoryQuests do
        for objectiveName, objectiveInfo in questInfo.Objectives do
            local objectiveType = objectiveInfo.Type
            uniqueQuestTypes[objectiveType] = true
        end
    end

    for questType in uniqueQuestTypes do
        if QuestsInfo.QuestsWithObjective[questType] then
            QuestsInfo.QuestsWithObjective[questType][category] = nil
        end
    end

    QuestsInfo.Categories[category] = nil
    QuestsInfo.Quests[category] = nil
    Nodes.QUEST_CATEGORY_UNLOADED:FireSelf(category)
    print(`[QUESTS] Unloaded {category} category successfully.`)
end

function QuestsInfo:ReplicateCategory(categoryName: string, categoryData: { any })
    assert(RunService:IsServer(), `This method can only be called from the server!`)

    local cleanup = {}

    QuestsInfo:LoadCategory(categoryName, categoryData)

    table.insert(
        cleanup,
        Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(player: Player, playerClass)
            Nodes.LOAD_QUEST_CATEGORY:FireClient(player, categoryName, categoryData)
        end)
    )
    table.insert(
        cleanup,
        Nodes.QUEST_CATEGORY_LOADED:Connect(function(loadedCategory: string, _, _, newCategoryData: any)
            if loadedCategory == categoryName then
                categoryData = newCategoryData
                Nodes.LOAD_QUEST_CATEGORY:FireAllClients(categoryName, categoryData)
            end
        end)
    )
    table.insert(cleanup, function()
        QuestsInfo:UnloadCategory(categoryName)
        Nodes.UNLOAD_QUEST_CATEGORY:FireAllClients(categoryName)
    end)

    return cleanup
end

-- Init
for _, category in script:GetChildren() do
    QuestsInfo:LoadCategoryModule(category)
end

-- Nodes
Nodes.QUEST_LOADED:IgnoreClient()
Nodes.QUEST_CATEGORY_LOADED:IgnoreClient()
Nodes.QUEST_CATEGORY_UNLOADED:IgnoreClient()

Nodes.LOAD_QUEST_CATEGORY:IgnoreClient()
Nodes.LOAD_QUEST_CATEGORY:Connect(function(...)
    QuestsInfo:LoadCategory(...)
end)

Nodes.UNLOAD_QUEST_CATEGORY:IgnoreClient()
Nodes.UNLOAD_QUEST_CATEGORY:Connect(function(...)
    QuestsInfo:UnloadCategory(...)
end)

return QuestsInfo
