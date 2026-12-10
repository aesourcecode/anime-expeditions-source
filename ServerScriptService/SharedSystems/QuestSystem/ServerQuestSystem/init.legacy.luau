local PlayerService = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Shared
local Information = require(Shared.Information)
local QuestsInformation = Information.Quests
local CategoryHandler = require(script.CategoryHandlers)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)

local NewRandom = Random.new()

local Quests = {}

local function getDefaultQuestData()
    return {
        Completed = false,
        Claimed = false,
        ClaimedAt = nil,

        ObjectiveProgress = {
            -- [ObjectiveName] = 0-inf
        }
    }
end

local function getDefaultCategoryData()
    return {
        Completed = false,
        Claimed = false,

        Quests = {}
    }
end

-- // Utilities
local function getRandomSeed()
    return NewRandom:NextInteger(1, 1e9)
end

local function compare(checkType: Types.QuestCheckType, actualValue: any, expectedValue: any)
    if checkType == "Equals" then
        return actualValue == expectedValue
    elseif checkType == "NotEquals" then
        return actualValue ~= expectedValue
    elseif checkType == "AtLeast" then
        return actualValue >= expectedValue
    elseif checkType == "AtMost" then
        return actualValue <= expectedValue
    elseif checkType == "HasValue" then
        return actualValue ~= nil
    elseif checkType == "AnyOf" then
        if typeof(expectedValue) == "table" then
            for _, v in expectedValue do
                if typeof(actualValue) == "table" then
                    if table.find(actualValue, v) then
                        return true
                    end
                else
                    if actualValue == v then
                        return true
                    end
                end
            end
            return false
        else
            if typeof(actualValue) == "table" then
                return table.find(actualValue, expectedValue) ~= nil
            else
                return actualValue == expectedValue
            end
        end
    elseif checkType == "AllOf" then
        if typeof(expectedValue) == "table" and typeof(actualValue) == "table" then
            for _, v in expectedValue do
                if not table.find(actualValue, v) then
                    return false
                end
            end
            return true
        end
        return false
    elseif checkType == "KeyEquals" then
        if typeof(expectedValue) ~= "table" then
            warn("KeyEquals require table!")
            return false
        end

        local key, value = expectedValue[1], expectedValue[2]
        if typeof(actualValue) == "table" then
            local valueInKey = actualValue[key]

            if typeof(valueInKey) == "table" then
                return table.find(valueInKey, value) ~= nil
            else
                return valueInKey == value
            end
        end

        return false
    end

    return false
end

local function evaluateQuestCondition(
    expectedConditions: Types.QuestConditionArray?,
    conditions: { [string]: any }?
): boolean
    local expectedConditions = expectedConditions or {}
    local conditions = conditions or {}

    for _, expectedCondition in expectedConditions do
        local checkType = expectedCondition.CheckType
        local expectedValue = expectedCondition.Value
        local value = conditions[expectedCondition.ValueName]

        if value == nil then
            return false
        end

        if not compare(checkType, value, expectedValue) then
            return false
        end
    end

    return true
end

local function ensure(replica: {}, path: { string }, default: any): ()
    local ref = replica.Data

    for i = 1, #path - 1 do
        ref = ref[path[i]]
        if not ref then
            return
        end
    end

    if not ref[path[#path]] then
        replica:Set(path, default)
    end
end

local function reconcile(
    playerReplica: ReplicaServer.Replica,
    category: string,
    questName: string?,
    objectiveName: string?
): {}
    local categoryInfo = Information.Quests:GetCategoryInfo(category)
    local defaultCategoryData = getDefaultCategoryData()
    local defaultQuestData = getDefaultQuestData()

    if categoryInfo.ResetTime then
        defaultCategoryData.ResetKey = Information.Quests:GetCategoryResetKey(category)
    end
    if category then
        ensure(playerReplica, { "QuestData", category }, defaultCategoryData)
    end

    if questName then
        ensure(playerReplica, { "QuestData", category, "Quests", questName }, defaultQuestData)
    end

    if objectiveName then
        ensure(playerReplica, { "QuestData", category, "Quests", questName, "ObjectiveProgress", objectiveName }, 0)
    end
    return playerReplica.Data.QuestData
end

local function getQuestObjectives(playerClass: PlayerClasses.Class, categoryName: string, questName: string): {}
    local questData = playerClass:GetQuestData(categoryName, questName)

    if questData and questData.Objectives then
        return questData.Objectives
    end

    return QuestsInformation:GetQuestObjectives(categoryName, questName)
end

local function calculateProgressFromItems(items: {}, objectiveInfo: {}): number
    local conditions = objectiveInfo.Conditions
    local countMode = objectiveInfo.CountMode or "Count"

    if countMode == "Unique" then
        local uniqueField = objectiveInfo.UniqueField or "Asset"
        local seen = {}
        local count = 0

        for _, itemData in items do
            if evaluateQuestCondition(conditions, itemData) then
                local key = itemData[uniqueField]

                if key ~= nil and not seen[key] then
                    seen[key] = true
                    count += 1
                end
            end
        end

        return count
    end

    if countMode == "MaxDuplicates" then
        local groupField = objectiveInfo.GroupField or "Asset"
        local counts = {}
        local highest = 0

        for _, itemData in items do
            if evaluateQuestCondition(conditions, itemData) then
                local key = itemData[groupField]

                if key ~= nil then
                    local count = (counts[key] or 0) + 1
                    counts[key] = count

                    if count > highest then
                        highest = count
                    end
                end
            end
        end

        return highest
    end

    local count = 0

    for _, itemData in items do
        if evaluateQuestCondition(conditions, itemData) then
            count += 1
        end
    end

    return count
end

-- Converts a player's asset inventory data into a hybrid dict of each asset's data and
-- info. Output: { [AssetID] = AssetData & AssetInfo }
local function getAssetInventoryObjectiveInfo(assetType: string, assets: {}, includeEvolutionAncestors: boolean?): {}
    local isUnit = assetType == "Unit"
    local output = {}

    for assetId, assetData in assets do
        local assetName = assetData.Asset or assetId
        local assetInfo = Information:GetAsset(assetName)
        if not assetInfo then
            continue
        end

        local objectiveInfo = TableUtils.Merge(assetInfo, assetData)
        output[assetId] = objectiveInfo

        if isUnit then
            -- Store evolved value for certain quests
            objectiveInfo.IsEvolved = Information.Evolutions:IsEvolvedUnit(assetName)

            -- Expose unit tags to objective info
            local upgradeInfo = assetInfo.UpgradeInfo or {}
            local placementStats = upgradeInfo[0] or {}
            objectiveInfo.Tags = placementStats.Tags

            if includeEvolutionAncestors then
                local seen = { [assetName] = true }
                local ancestor = Information.Evolutions:GetUnevolvedUnit(assetName)
                while ancestor and not seen[ancestor] do
                    seen[ancestor] = true
                    local ancestorInfo = Information:GetAsset(ancestor)
                    if ancestorInfo then
                        local ancestorData = TableUtils.Merge(ancestorInfo, assetData)
                        ancestorData.Asset = ancestor
                        ancestorData.IsEvolved = Information.Evolutions:IsEvolvedUnit(ancestor)
                        local ancestorStats = (ancestorInfo.UpgradeInfo or {})[0] or {}
                        ancestorData.Tags = ancestorStats.Tags
                        output[tostring(assetId) .. ":ancestor:" .. ancestor] = ancestorData
                    end
                    ancestor = Information.Evolutions:GetUnevolvedUnit(ancestor)
                end
            end
        end
    end
    return output
end

local function applyIncrementObjectiveProgress(
    playerClass: PlayerClasses.Class,
    categoryName: string,
    questName: string,
    objectiveName: string,
    objectiveInfo: {},
    amount: number,
    questConditions: {}
): number?
    local questData = playerClass:GetQuestData(categoryName, questName)
    local objectivesData = questData and questData.ObjectiveProgress or {}
    local oldProgress = objectivesData[objectiveName] or 0
    local countMode = objectiveInfo.CountMode or "Count"

    if countMode == "MaxValue" then
        local value = questConditions[objectiveInfo.ValueField]
        if typeof(value) ~= "number" or value ~= value then
            return nil
        end
        return math.max(oldProgress, value)
    end

    if countMode == "MaxDuplicates" then
        local groupField = objectiveInfo.GroupField or "Asset"
        local groupValue = questConditions[groupField]

        if groupValue == nil then
            return nil
        end

        local objectiveDataPath = { "QuestData", categoryName, "Quests", questName, "ObjectiveData", objectiveName }
        local objectiveData = playerClass:Get(objectiveDataPath)

        if not objectiveData then
            objectiveData = {
                Counts = {}
            }

            playerClass:ReconcileSet(objectiveDataPath, objectiveData)
        elseif not objectiveData.Counts then
            objectiveData.Counts = {}
            playerClass:ReconcileSet({
                "QuestData",
                categoryName,
                "Quests",
                questName,
                "ObjectiveData",
                objectiveName,
                "Counts"
            }, objectiveData.Counts)
        end

        local newCount = (objectiveData.Counts[groupValue] or 0) + amount

        playerClass:Set({
            "QuestData",
            categoryName,
            "Quests",
            questName,
            "ObjectiveData",
            objectiveName,
            "Counts",
            groupValue
        }, newCount)

        return math.max(oldProgress, newCount)
    end

    return oldProgress + amount
end

local function updateCategoryCompletion(
    player: Player,
    playerClass: PlayerClasses.Class,
    categoryName: string,
    overrideQuestName: string?,
    overrideObjectiveName: string?,
    overrideProgress: number?
): ()
    local categoryInfo = Information.Quests:GetCategoryInfo(categoryName)
    if not categoryInfo then
        return
    end

    local categoryData = playerClass:GetQuestCategoryData(categoryName)
    if not categoryData or categoryData.Completed then
        return
    end

    local newCategoryProgress = Quests.CalculateCategoryProgress(
        player,
        categoryName,
        overrideQuestName,
        overrideObjectiveName,
        overrideProgress
    )
    if newCategoryProgress < 1 then
        return
    end

    playerClass:SendMessage(`[{categoryInfo.DisplayName}: All Quests Completed!]`)
    playerClass:Set({ "QuestData", categoryName, "Completed" }, true)
end

-- // Calculate quest/category total progress
function Quests.CalculateQuestProgress(
    player: Player,
    categoryName: string,
    questName: string,
    overrideObjectiveName: string?,
    overrideProgress: number?
): number
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local questData = playerClass:GetQuestData(categoryName, questName)
    if not questData then
        return 0
    end

    local objectivesData = questData.ObjectiveProgress or {}
    local allObjectives = getQuestObjectives(playerClass, categoryName, questName)

    local totalProgress = 0
    local objectivesCount = 0

    for objectiveName, objectiveInfo in allObjectives do
        objectivesCount += 1

        local progress = objectivesData[objectiveName] or 0

        if objectiveName == overrideObjectiveName then
            progress = overrideProgress or 0
        end

        local requiredProgress = objectiveInfo.Goal or 1

        if requiredProgress > 0 then
            totalProgress += math.clamp(progress / requiredProgress, 0, 1)
        end
    end

    if objectivesCount == 0 then
        -- warn(`Objectives not found for:[{category}]: {questName} `)
        return 0
    end

    return totalProgress / objectivesCount
end

-- (NOT USED ANYWHERE!)
function Quests.CalculateCategoryProgress(
    player: Player,
    category: string,
    overrideQuestName: string?,
    overrideObjectiveName: string?,
    overrideProgress: number?
): number
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local questData = playerClass.Replica.Data.QuestData

    if not questData[category] then
        return 0
    end

    local allQuests = QuestsInformation.Quests[category]

    local totalProgress = 0
    local questsCount = 0

    for questName, questInfo in allQuests do
        questsCount += 1

        local progress
        if questName == overrideQuestName then
            progress =
                Quests.CalculateQuestProgress(player, category, questName, overrideObjectiveName, overrideProgress)
        else
            progress = Quests.CalculateQuestProgress(player, category, questName)
        end

        local requiredProgress = 1

        if requiredProgress > 0 then
            totalProgress += math.clamp(progress / requiredProgress, 0, 1)
        end
    end

    if questsCount == 0 then
        warn(`Quests not found for: {category}`)
        return 0
    end

    return totalProgress / questsCount
end

-- // Verify quests
function Quests.IsActive(player: Player, category: string, questName: string): boolean
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local questData = playerClass.Replica.Data.QuestData
    assert(questData, `Quest data not found for player {player.Name}!`)

    if not questData[category] then
        return false
    end

    if not questData[category].Quests[questName] then
        return false
    end

    return true
end

function Quests.IsCompleted(player: Player, category: string, questName: string): boolean
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local questData = playerClass.Replica.Data.QuestData
    assert(questData, `Quest data not found for player {player.Name}!`)

    if not Quests.IsActive(player, category, questName) then
        return false
    end

    return questData[category].Quests[questName].Completed == true
end

function Quests.IsClaimed(player: Player, category: string, questName: string): boolean
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local questData = playerClass.Replica.Data.QuestData
    assert(questData, `Quest data not found for player {player.Name}!`)

    if not Quests.IsActive(player, category, questName) then
        return false
    end

    return questData[category].Quests[questName].Claimed == true
end

function Quests.HasQuest(player: Player, category: string, questName: string): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end
    return playerClass:HasQuest(category, questName)
end

-- // Reset Quests/Categories
function Quests.ResetQuest(player: Player, category: string, questName: string): ()
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local playerReplica = playerClass.Replica

    if not playerReplica.Data.QuestData[category] then
        local default = getDefaultCategoryData()
        playerReplica:Set({ "QuestData", category }, default)
    end

    local default = getDefaultQuestData()
    playerReplica:Set({ "QuestData", category, "Quests", questName }, default)
end

function Quests.GetResetCategoryData(player: Player, category: string): ({}, boolean)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local categoryData = getDefaultCategoryData()
    local categoryInfo = Information.Quests:GetCategoryInfo(category)

    if categoryInfo.Fill then
        categoryData = playerClass:GetQuestCategoryData(category) or categoryData
    end

    local hasHandler = false

    -- Overwrite default category data
    if categoryInfo.DataRequired and CategoryHandler[category] then
        categoryData, hasHandler = CategoryHandler[category](playerClass, categoryData), true
    end

    return categoryData, hasHandler
end

function Quests.TryResetCategory(player: Player, category: string): ()
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local resetKey = Information.Quests:GetCategoryResetKey(category)
    local playerResetKey = playerClass:Get({ "QuestData", category, "ResetKey" })

    if playerResetKey ~= resetKey then
        Quests.ResetCategory(player, category, true)
    end
end

function Quests.ResetCategory(player: Player, category: string, announce: boolean?): ()
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    if announce then
        local categoryInfo = Information.Quests.Categories[category] or {}
        local displayName = categoryInfo.DisplayName or category
        playerClass:SendMessage(`All {displayName} quests reset!`)
    end

    local newCategoryData = Quests.GetResetCategoryData(player, category)
    local resetKey = Information.Quests:GetCategoryResetKey(category)
    if resetKey then
        newCategoryData.ResetKey = resetKey
    end

    playerClass.Replica:Set({ "QuestData", category }, newCategoryData)
end

-- maybe add callback that will modify quest data before setting it, idk
function Quests.AddQuest(player: Player, category: string, questName: string, message: string?): boolean
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local playerQuestData = playerClass.Replica.Data.QuestData
    local categoryData = playerQuestData[category]
    local questData = categoryData and categoryData.Quests[questName]

    if questData then
        warn(`[{category}]: {questName} already exist in player {player.Name} data!`)
        return
    end

    if message then
        playerClass:SendMessage(message)
    end

    reconcile(playerClass.Replica, category, questName)
    return true
end

function Quests.RemoveQuest(player: Player, category: string, questName: string)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local questData = playerClass:Get({ "QuestData", category, "Quests", questName })
    if questData then
        local objectiveProgress = questData.ObjectiveProgress or {}
        for objectiveName in objectiveProgress do
            playerClass:CancelDeferred({
                "QuestData",
                category,
                "Quests",
                questName,
                "ObjectiveProgress",
                objectiveName
            })
        end
        playerClass:Set({ "QuestData", category, "Quests", questName }, nil)
    end
end

function Quests.SetObjectiveProgress(
    player: Player,
    categoryName: string,
    questName: string,
    objectiveName: string,
    objectiveInfo: {},
    progress: number,
    deferTime: number?
): ()
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local playerReplica = playerClass.Replica
    local categoryInfo = Information.Quests:GetCategoryInfo(categoryName)
    local questInfo = Information.Quests:GetQuestInfo(categoryName, questName)

    if not categoryInfo or not questInfo then
        return
    end

    reconcile(playerReplica, categoryName, questName, objectiveName)

    local questData = playerClass:GetQuestData(categoryName, questName)
    if not questData then
        return
    end

    local objectivesData = questData.ObjectiveProgress or {}
    local oldProgress = objectivesData[objectiveName] or 0

    if oldProgress ~= progress then
        local path = { "QuestData", categoryName, "Quests", questName, "ObjectiveProgress", objectiveName }

        if deferTime then
            playerClass:SetDeferred(path, progress, deferTime)
        else
            playerClass:Set(path, progress)
        end
    end

    -- Mark quest as completed
    local isCompleted = questData.Completed == true
    local shouldComplete = Quests.CalculateQuestProgress(player, categoryName, questName, objectiveName, progress) >= 1

    if shouldComplete and not isCompleted then
        local categoryDisplayName = categoryInfo.DisplayName
        local completedName = questInfo.DisplayName
        if categoryName == "Unit" then
            local trialUnit = nil
            for _, objectiveInfo in questInfo.Objectives or {} do
                for _, condition in objectiveInfo.Conditions or {} do
                    if condition.ValueName == "TrialUnit" and type(condition.Value) == "string" then
                        trialUnit = condition.Value
                        break
                    end
                end
                if trialUnit then
                    break
                end
            end
            if not trialUnit and Information.UnitTrials:GetTrialInfo(questName) then
                trialUnit = questName
            end

            if trialUnit then
                local trialInfo = Information.UnitTrials:GetTrialInfo(trialUnit)
                local mapData = Information.UnitTrials:GetTrialMapData(trialUnit)
                local featuredEquipment = (trialInfo and trialInfo.FeaturedEquipment)
                    or (mapData and mapData.FeaturedEquipment)
                if type(featuredEquipment) == "string" and featuredEquipment ~= "" then
                    categoryDisplayName = "Equipment"
                    local trialDisplayName = Information.UnitTrials:GetDisplayName(trialUnit)
                    if trialDisplayName ~= "" then
                        completedName = trialDisplayName
                    end
                else
                    local assetInfo = Information:GetAsset(trialUnit)
                    local unitDisplayName = assetInfo and assetInfo.DisplayName
                    if type(unitDisplayName) == "string" and unitDisplayName ~= "" and unitDisplayName ~= trialUnit then
                        completedName = unitDisplayName
                    elseif
                        completedName == trialUnit
                        or completedName == questName
                        or completedName == nil
                        or completedName == ""
                    then
                        local trialDisplayName = Information.UnitTrials:GetDisplayName(trialUnit)
                        if trialDisplayName ~= "" then
                            completedName = trialDisplayName
                        end
                    end
                end
            end
        end

        playerClass:SendMessage(`[{categoryDisplayName}: {completedName} completed!]`)
        playerClass:Set({ "QuestData", categoryName, "Quests", questName, "Completed" }, true)

        if categoryInfo.AutoClaimOnCompletion or questInfo.AutoClaimOnCompletion then
            Quests.ClaimQuest(player, categoryName, questName)
        end
    elseif isCompleted and not shouldComplete and objectiveInfo.LockOnComplete == false then
        playerClass:Set({ "QuestData", categoryName, "Quests", questName, "Completed" }, false)
    end
end

-- // Increment quest objectives
function Quests.IncrementObjective(
    player: Player,
    objectiveType: string,
    amount: number,
    questConditions: {}?,
    deferTime: number
): ()
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local questConditions = questConditions or {}
    local playerReplica = playerClass.Replica
    local questData = playerReplica.Data.QuestData

    local questList = Information.Quests.QuestsWithObjective[objectiveType]
    if not questList then
        -- warn(`Quests with objectiveType: {objectiveType} not found!`)
        return
    end

    for categoryName, categoryQuests in questList do
        for questName, questObjectives in categoryQuests do
            -- Information
            local categoryInfo = Information.Quests:GetCategoryInfo(categoryName)
            local questInfo = Information.Quests:GetQuestInfo(categoryName, questName)
            if not categoryInfo or not questInfo then
                continue
            end

            local requiredEvent = categoryInfo.RequiredEvent
            if requiredEvent and not Nodes.EVENT_IS_ACTIVE:InvokeSelf(requiredEvent) then
                continue
            end

            -- Data
            local categoryData = questData[categoryName]
            local playerQuestData = categoryData and categoryData.Quests[questName]

            -- Check if category quests must be initialized beforehand
            if categoryInfo.DataRequired then
                -- If quest is not active skip it, category not initialized
                if not playerQuestData then
                    continue
                end

                -- Overwrite objectives
                if playerQuestData.Objectives then
                    questObjectives = playerQuestData.Objectives
                end
            end

            if playerQuestData and playerQuestData.Claimed then
                continue
            end

            -- Skip if quest already completed
            if Quests.IsCompleted(player, categoryName, questName) then
                -- warn(`[{categoryName}]: Quest {questName} already comleted!`)
                continue
            end

            for objectiveName, objectiveInfo in questObjectives do
                -- Compare context
                if objectiveType ~= objectiveInfo.Type then
                    continue
                end

                -- Older weekly quests can retain their original objective definition in
                -- saved data. Use the corrected level semantics without rewriting that
                -- saved definition.
                if
                    categoryName == "Expedition_Weekly"
                    and questName == "Leveling"
                    and objectiveType == "PayloadLevel"
                then
                    objectiveInfo = table.clone(objectiveInfo)
                    objectiveInfo.CountMode = "MaxValue"
                    objectiveInfo.ValueField = "Level"
                    objectiveInfo.Conditions = {}
                end

                if not evaluateQuestCondition(objectiveInfo.Conditions, questConditions) then
                    continue
                end

                -- Reconcile category/quest/obejctives data
                reconcile(playerReplica, categoryName, questName, objectiveName)

                local progress = applyIncrementObjectiveProgress(
                    playerClass,
                    categoryName,
                    questName,
                    objectiveName,
                    objectiveInfo,
                    amount,
                    questConditions
                )

                if progress == nil then
                    continue
                end

                local objectiveDeferTime = nil
                local countMode = objectiveInfo.CountMode or "Count"
                if countMode == "Count" then
                    objectiveDeferTime = deferTime or 0.1
                end

                Quests.SetObjectiveProgress(
                    player,
                    categoryName,
                    questName,
                    objectiveName,
                    objectiveInfo,
                    progress,
                    objectiveDeferTime
                )

                -- Category Mark category as completed
                updateCategoryCompletion(player, playerClass, categoryName, questName, objectiveName, progress)
            end
        end
    end
end

function Quests.RefreshStateObjective(player: Player, objectiveType: string): ()
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local questList = Information.Quests.QuestsWithObjective[objectiveType]
    if not questList then
        return
    end

    for categoryName, categoryQuests in questList do
        local categoryInfo = Information.Quests:GetCategoryInfo(categoryName)
        if not categoryInfo then
            continue
        end

        for questName, questObjectives in categoryQuests do
            local categoryData = playerClass.Replica.Data.QuestData[categoryName]
            local questData = categoryData and categoryData.Quests[questName]

            if categoryInfo.DataRequired and not questData then
                continue
            end

            if questData and questData.Claimed then
                continue
            end

            if Quests.IsCompleted(player, categoryName, questName) then
                continue
            end

            if questData and questData.Objectives then
                questObjectives = questData.Objectives
            end

            for objectiveName, objectiveInfo in questObjectives do
                if objectiveInfo.Type ~= objectiveType then
                    continue
                end

                local progress = 0

                if objectiveType == "OwnAsset" then
                    local assetType = objectiveInfo.AssetType
                    local typeInfo = assetType and Information.AssetTypes[assetType]
                    local dataKey = typeInfo and typeInfo.DataKey
                    local assets = dataKey and playerClass:Get({ dataKey })

                    if assets then
                        local objectiveAssets =
                            getAssetInventoryObjectiveInfo(assetType, assets, categoryName == "HeadlinerHunt")
                        progress = calculateProgressFromItems(objectiveAssets, objectiveInfo)
                    end
                elseif objectiveType == "OwnExpeditionBuilding" then
                    local buildings = playerClass:Get({ "ExpeditionData", "Buildings" })

                    if buildings then
                        progress = calculateProgressFromItems(buildings, objectiveInfo)
                    end
                elseif objectiveType == "IndexData" then
                    local indexType = objectiveInfo.IndexType
                    local indexData = playerClass:Get({ "Index", indexType }) or {}

                    if indexData then
                        progress = calculateProgressFromItems(indexData, objectiveInfo)
                    end
                end

                Quests.SetObjectiveProgress(player, categoryName, questName, objectiveName, objectiveInfo, progress)

                -- Category Mark category as completed
                updateCategoryCompletion(player, playerClass, categoryName, questName, objectiveName, progress)
            end
        end
    end
end

-- // Queue State Objective Refreshes
local queuedStateRefreshes = {}

function Quests.QueueRefreshStateObjective(player: Player, objectiveType: string): ()
    local playerQueue = queuedStateRefreshes[player]

    if not playerQueue then
        playerQueue = {}
        queuedStateRefreshes[player] = playerQueue
    end

    if playerQueue[objectiveType] then
        return
    end

    playerQueue[objectiveType] = true

    task.defer(function()
        local currentQueue = queuedStateRefreshes[player]
        if currentQueue then
            currentQueue[objectiveType] = nil

            if not next(currentQueue) then
                queuedStateRefreshes[player] = nil
            end
        end

        if player.Parent then
            Quests.RefreshStateObjective(player, objectiveType)
        end
    end)
end

-- // Handle Claim
function Quests.GetQuestRewards(player: Player, category: string, questName: string): {}
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local categoryInfo = Information.Quests:GetCategoryInfo(category)
    local questInfo = Information.Quests:GetQuestInfo(category, questName)
    return table.clone(questInfo.Rewards or {})
end

function Quests.GiveRewards(player: Player, rewards: { Types.RewardEntry }?, hidePrompt: boolean?): {}?
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local rewards: { Types.RewardEntry } = rewards or {}
    local _, _, receivedRewards = playerClass:TryRewardEntries(rewards, nil, nil, nil, {
        SourceType = "Quest"
    })

    if not hidePrompt and next(rewards) then
        task.spawn(function()
            playerClass:QueueRewardCutscenes(rewards, true, true)
            playerClass:PromptObtainedRewardSlots(rewards)
        end)
    end
    return rewards
end

function Quests.ClaimQuest(
    player: Player,
    category: string,
    questName: string,
    holdRewards: boolean?,
    hidePrompt: boolean?
): { Types.RewardEntry }?
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local categoryInfo = Information.Quests:GetCategoryInfo(category)
    local questInfo = Information.Quests:GetQuestInfo(category, questName)
    if not questInfo then
        return
    end

    -- If tied to an event, only allow claiming when event is active
    local requiredEvent = categoryInfo.RequiredEvent
    if requiredEvent and not Nodes.EVENT_IS_ACTIVE:InvokeSelf(requiredEvent) then
        return
    end
    if questInfo.Claimable == false then
        return
    end
    if
        not Quests.IsCompleted(player, category, questName)
        and Quests.CalculateQuestProgress(player, category, questName) < 1
    then
        return
    end
    if Quests.IsClaimed(player, category, questName) then
        return
    end

    if questInfo.Prerequisites then
        for _, requiredQuest in questInfo.Prerequisites do
            if not Quests.IsClaimed(player, category, requiredQuest) then
                return
            end
        end
    end

    if categoryInfo.ResetTimeCompletionLimit then
        local claimedAmount = playerClass:Get({ "QuestData", category, "ClaimedAmount" }) or 0
        if claimedAmount >= categoryInfo.ResetTimeCompletionLimit then
            playerClass:SendWarning(
                `You've claimed the max {categoryInfo.DisplayName or category} quests until the next reset!`
            )
            return
        end
    end

    -- Give Rewards
    local possibleRewards = Quests.GetQuestRewards(player, category, questName)
    local canReceiveRewards, fullAssets = playerClass:CanReceiveRewards(possibleRewards)
    if not canReceiveRewards then
        playerClass:SendWarning(`You don't have enough inventory space! ({fullAssets})`)
        return
    end

    playerClass:SetValues({ "QuestData", category, "Quests", questName }, {
        Completed = true,
        Claimed = true,
        ClaimedAt = os.time()
    })
    if categoryInfo.ResetTimeCompletionLimit then
        local claimedAmount = playerClass:Get({ "QuestData", category, "ClaimedAmount" }) or 0
        playerClass:Set({ "QuestData", category, "ClaimedAmount" }, claimedAmount + 1)
    end

    -- Add guild exp
    Nodes.GUILD_ADDEXP:FireSelf(
        player,
        Information.GuildInfo.EXP_PER_QUEST_COMPLETE,
        Information.GuildInfo.MEMBER_EXP_PER_QUEST_COMPLETE
    )
    Nodes.QUEST_CLAIMED:FireSelf(player, category, questName)

    Quests.IncrementObjective(player, "ClaimQuest", 1, {
        QuestName = questName,
        QuestCategory = category,
        IsAchievement = string.sub(category, 1, 12) == "Achievement_"
    })

    -- Reset repeatable quests
    if questInfo.Repeatable then
        Quests.ResetQuest(player, category, questName)
    elseif questInfo.RemoveOnClaim then
        Quests.RemoveQuest(player, category, questName)
    end

    -- Reset repeatable category
    if categoryInfo.Repeatable then
        local categoryQuests = QuestsInformation.Quests[category]
        if categoryQuests then
            local allClaimed = true
            for questName in categoryQuests do
                if not Quests.IsClaimed(player, category, questName) then
                    allClaimed = false
                    break
                end
            end
            if allClaimed then
                Quests.ResetCategory(player, category)
            end
        end
    end

    local rewards = Quests.GetQuestRewards(player, category, questName)
    if not holdRewards then
        return Quests.GiveRewards(player, rewards, hidePrompt)
    end
    return rewards
end

function Quests.PlayerClaimQuest(
    player: Player,
    category: string,
    questName: string,
    holdRewards: boolean?,
    hidePrompt: boolean?
): { Types.RewardEntry }?
    local categoryInfo = Information.Quests:GetCategoryInfo(category)
    local questInfo = Information.Quests:GetQuestInfo(category, questName)
    if not questInfo or categoryInfo.ServerControlled or questInfo.ServerControlled then
        return
    end

    return Quests.ClaimQuest(player, category, questName, holdRewards, hidePrompt)
end

function Quests.ClaimAll(player: Player): ()
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local playerReplica = playerClass.Replica
    local replicaData = playerReplica.Data
    local questData = replicaData.QuestData

    for category, categoryData in questData do
        local categoryInfo = Information.Quests.Categories[category]
        if not categoryInfo then
            continue
        end

        local requiredEvent = categoryInfo.RequiredEvent
        if requiredEvent and not Nodes.EVENT_IS_ACTIVE:InvokeSelf(requiredEvent) then
            continue
        end

        -- Do not claim quests hidden from quest menu
        if categoryInfo.HideFromMenu and not categoryInfo.ClaimAllAllowed then
            continue
        end

        -- Group rewards
        local totalRewards = {}
        for questName in categoryData.Quests do
            local questRewards = Quests.PlayerClaimQuest(player, category, questName, true)
            if not questRewards then
                continue
            end

            TableUtils.MutExtend(totalRewards, questRewards)
        end

        if #totalRewards > 0 then
            Quests.GiveRewards(player, totalRewards)
        end
    end
end

-- Attempt to claim all quests in a category
function Quests.ClaimAllCategory(player: Player, category: string, hidePrompt: boolean?): ()
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local categoryInfo = Information.Quests.Categories[category]
    local requiredEvent = categoryInfo.RequiredEvent
    if requiredEvent and not Nodes.EVENT_IS_ACTIVE:InvokeSelf(requiredEvent) then
        return
    end

    local categoryData = playerClass:GetQuestCategoryData(category)
    if not categoryData then
        warn("Unable to find category data", category)
        return
    end
    if not categoryData.Quests then
        warn("Unable to find quests in category", category)
        return
    end

    -- Group rewards
    local totalRewards = {}
    for questName in categoryData.Quests do
        local questRewards = Quests.PlayerClaimQuest(player, category, questName, true)
        if not questRewards then
            continue
        end

        TableUtils.MutExtend(totalRewards, questRewards)
    end

    if #totalRewards > 0 then
        Quests.GiveRewards(player, totalRewards, hidePrompt)

        if not hidePrompt then
            local categoryName = categoryInfo.DisplayName or category
            playerClass:SendMessage(`Successfuly claimed all {categoryName} rewards!`)
        end
    end
    return totalRewards
end

-- Attempt to claim all quests in the specified categories
function Quests.ClaimAllCategories(player: Player, categories: { string }, hidePrompt: boolean?): ()
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local totalRewards = {}

    for _, category in categories do
        local categoryInfo = Information.Quests.Categories[category]
        local requiredEvent = categoryInfo.RequiredEvent
        if requiredEvent and not Nodes.EVENT_IS_ACTIVE:InvokeSelf(requiredEvent) then
            continue
        end

        local categoryData = playerClass:GetQuestCategoryData(category)
        if not categoryData then
            warn("Unable to find category data", category)
            continue
        end
        if not categoryData.Quests then
            warn("Unable to find quests in category", category)
            continue
        end

        -- Group rewards
        for questName in categoryData.Quests do
            local questRewards = Quests.PlayerClaimQuest(player, category, questName, true)
            if not questRewards then
                continue
            end

            TableUtils.MutExtend(totalRewards, questRewards)
        end
    end

    if #totalRewards > 0 then
        Quests.GiveRewards(player, totalRewards, hidePrompt)
    end
    return totalRewards
end

-- Claim category rewards for completing all quests inside category
function Quests.ClaimCategory(player: Player, category: string, holdRewards: boolean?): boolean?
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local playerReplica = playerClass.Replica
    local replicaData = playerReplica.Data
    local questData = replicaData.QuestData

    local categoryInfo = Information.Quests.Categories[category]
    local requiredEvent = categoryInfo.RequiredEvent
    if requiredEvent and not Nodes.EVENT_IS_ACTIVE:InvokeSelf(requiredEvent) then
        return
    end

    local categoryData = playerClass:GetQuestCategoryData(category)
    assert(categoryData, `Unable to find category: {category}`)
    assert(categoryData.Quests, `Unable to find quests for category: {category}`)

    local categoryCompleted = questData[category] and questData[category].Completed == true
    if not categoryCompleted then
        playerClass:SendWarning(`You don't have all the quests completed!`)
        return
    end

    if questData[category] and questData[category].Claimed == true then
        playerClass:SendWarning(`You've already claimed these rewards!`)
        return
    end

    local rewards = categoryInfo.Rewards
    if not rewards then
        playerClass:SendWarning(`This category doesn't have rewards to claim!`)
        return
    end

    playerReplica:SetValues({ "QuestData", category }, {
        Claimed = true,
        ClaimedAt = os.time()
    })

    if not holdRewards then
        Quests.GiveRewards(player, rewards)
    end
end

function Quests.GetCategoryTemplate(categoryName: string)
    local template = script.QuestTemplate:Clone()
    template.Name = categoryName
    template.Parent = Shared.Information.Quests
    return template
end

-- // QoL
function Quests.PinQuest(player: Player, category: string, questName: string): ()
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local hasQuest = playerClass:HasQuest(category, questName)
    assert(hasQuest, `Tried to pin quest they don't have`)

    local playerReplica = playerClass.Replica
    local questData = reconcile(playerReplica, category, questName)

    local oldValue = questData[category].Quests[questName].Pinned
    local categoryInfo = QuestsInformation:GetCategoryInfo(category)
    if oldValue and categoryInfo and categoryInfo.LockedPins then
        return
    end
    if oldValue then
        playerReplica:Set({ "QuestData", category, "Quests", questName, "Pinned" }, nil)
    else
        playerReplica:Set({ "QuestData", category, "Quests", questName, "Pinned" }, os.time())
    end
end

-- // Events
function Quests.OnPlayerAdded(player: Player, playerClass: PlayerClasses.Class): ()
    for category, info in Information.Quests.Categories do
        -- -- Automatically add new quests to data if info.AutoAdd and not
        -- playerClass:GetQuestCategoryData(category) then local newCategoryData =
        -- Quests.GetResetCategoryData(player, category)
        -- playerClass.Replica:Set({"QuestData", category}, newCategoryData) end

        -- Reset quests
        if not info.ResetTime then
            continue
        end
        Quests.TryResetCategory(player, category)
    end

    Quests.QueueRefreshStateObjective(player, "OwnAsset")
end

-- // Player Requests
function Quests.Request_ClaimQuest(player: Player, category: string, questName: string)
    return Quests.PlayerClaimQuest(player, category, questName)
end

function Quests.Request_ClaimCategory(player: Player, category: string)
    return Quests.ClaimCategory(player, category)
end

-- // Reset loop
task.spawn(function()
    while true do
        for category, info in Information.Quests.Categories do
            if not info.ResetTime then
                continue
            end

            for _, player in PlayerService:GetPlayers() do
                Quests.TryResetCategory(player, category)
            end
        end

        task.wait(10)
    end
end)
Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(Quests.OnPlayerAdded)

-- // NODE Connections

-- Server ONLY
Nodes.QUEST_INCREMENT_OBJECTIVE:IgnoreClient()
Nodes.QUEST_INCREMENT_OBJECTIVE:Connect(Quests.IncrementObjective)

Nodes.QUEST_REFRESH_STATE_OBJECTIVE:IgnoreClient()
Nodes.QUEST_REFRESH_STATE_OBJECTIVE:Connect(Quests.QueueRefreshStateObjective)

Nodes.QUEST_GET_DEFAULT_DATA:IgnoreClient()
Nodes.QUEST_GET_DEFAULT_DATA:Connect(getDefaultQuestData)

Nodes.QUEST_GET_DEFAULT_CATEGORY_DATA:IgnoreClient()
Nodes.QUEST_GET_DEFAULT_CATEGORY_DATA:Connect(getDefaultCategoryData)

Nodes.QUEST_GET_RESET_CATEGORY_DATA:IgnoreClient()
Nodes.QUEST_GET_RESET_CATEGORY_DATA:Connect(Quests.GetResetCategoryData)

Nodes.QUEST_ADD:IgnoreClient()
Nodes.QUEST_ADD:Connect(Quests.AddQuest)

Nodes.QUEST_REMOVE:IgnoreClient()
Nodes.QUEST_REMOVE:Connect(Quests.ResetQuest)

Nodes.QUEST_GET_TEMPLATE:IgnoreClient()
Nodes.QUEST_GET_TEMPLATE:Connect(Quests.GetCategoryTemplate)

Nodes.QUEST_TRY_RESET_CATEGORY:IgnoreClient()
Nodes.QUEST_TRY_RESET_CATEGORY:Connect(Quests.TryResetCategory)

Nodes.QUEST_RESET_CATEGORY:IgnoreClient()
Nodes.QUEST_RESET_CATEGORY:Connect(Quests.ResetCategory)

Nodes.HAS_QUEST:IgnoreClient()
Nodes.HAS_QUEST:Connect(Quests.HasQuest)

Nodes.QUEST_SERVER_CLAIM:IgnoreClient()
Nodes.QUEST_SERVER_CLAIM:Connect(Quests.ClaimQuest)

-- Server/Client
Nodes.QUEST_PIN:Connect(Quests.PinQuest)
Nodes.RECIPE_PIN:Connect(require(script.RecipePins))
Nodes.QUEST_CLAIM:Connect(Quests.Request_ClaimQuest)
Nodes.QUEST_CLAIM_CATEGORY:Connect(Quests.Request_ClaimCategory)

Nodes.QUEST_CLAIM_ALL_CATEGORY:Connect(Quests.ClaimAllCategory)
Nodes.QUEST_CLAIM_ALL_CATEGORIES:Connect(Quests.ClaimAllCategories)
Nodes.QUEST_CLAIM_ALL:Connect(Quests.ClaimAll)

Nodes.QUEST_IS_COMPLETED:HandleRequest(Quests.IsCompleted)
Nodes.QUEST_IS_ACTIVE:HandleRequest(Quests.IsActive)
Nodes.QUEST_IS_CLAIMED:HandleRequest(Quests.IsClaimed)

-- FOR TESTING!
Nodes.QUEST_RESET_ALL:IgnoreClient()
Nodes.QUEST_RESET_ALL:Connect(function(player)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)
    playerClass.Replica:Set({ "QuestData" }, {})

    for category in Information.Quests.Categories do
        Quests.ResetCategory(player, category)
    end
end)
