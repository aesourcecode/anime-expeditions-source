local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)

local IneptStoneQuest = {}
local category = "IneptStone"
local questName = "Charge"
local converting = setmetatable({}, { __mode = "k" })

local function getObjectives()
    return Information.Quests:GetQuestObjectives(category, questName)
end

local function tryConvert(playerClass, questData)
    if not questData.Completed or questData.Claimed or converting[playerClass] then
        return
    end
    if not playerClass:HasSufficientAsset("IneptStone", 1) then
        return
    end
    if playerClass:GetAssetReceivableAmount("PhilosophersStone", 1) < 1 then
        return
    end

    converting[playerClass] = true
    local source = { SourceType = "Quest" }
    local oldRewardAmount = playerClass:GetAssetAmount("PhilosophersStone")
    local success, result = pcall(function()
        if not playerClass:TryRemoveItem("IneptStone", 1, source) then
            return
        end
        playerClass:AddItem("PhilosophersStone", 1, nil, source)
    end)

    -- Inventory is updated immediately, even when replication is deferred.
    local received = playerClass:GetAssetAmount("PhilosophersStone") > oldRewardAmount
    if received then
        playerClass:SetValues({ "QuestData", category, "Quests", questName }, {
            Claimed = true,
            ClaimedAt = os.time()
        })
    elseif not playerClass:HasSufficientAsset("IneptStone", 1) then
        -- Preserve the charged stone if the reward could not be added.
        playerClass:AddItem("IneptStone", 1, nil, source)
    end
    converting[playerClass] = nil

    if not success then
        warn(result)
    end
    if received then
        playerClass:SendMessage("Your Inept Stone has transformed into a Philosopher's Stone!")
    end
end

function IneptStoneQuest.Reconcile(playerClass)
    if converting[playerClass] then
        return
    end

    local questData = playerClass:GetQuestData(category, questName)
    if not playerClass:HasSufficientAsset("IneptStone", 1) then
        if questData and not questData.Claimed then
            playerClass:Set({ "QuestData", category, "Quests", questName }, nil)
        end
        return
    end

    if not questData or questData.Claimed then
        local progress = {}
        for element in getObjectives() do
            progress[element] = 0
        end
        questData = {
            Completed = false,
            Claimed = false,
            ObjectiveProgress = progress
        }
        playerClass:ReconcileSet({ "QuestData", category }, {
            Completed = false,
            Claimed = false,
            Quests = { [questName] = questData }
        })
    end

    tryConvert(playerClass, questData)
    return questData
end

function IneptStoneQuest.OnStageCompleted(playerClass, equippedUnits)
    if converting[playerClass] then
        return
    end

    local questData = IneptStoneQuest.Reconcile(playerClass)
    if not questData or questData.Claimed or questData.Completed then
        return
    end

    local objectives = getObjectives()
    local progress = table.clone(questData.ObjectiveProgress)
    -- EquippedUnits contains one entry per hotbar slot, including duplicate elements.
    for _, assetName in equippedUnits or {} do
        local unitInfo = Information:GetAsset(assetName)
        local element = unitInfo and unitInfo.Element
        local objective = element and objectives[element]
        if objective then
            progress[element] = math.min((progress[element] or 0) + 1, objective.Goal)
        end
    end

    local completed = true
    for element, objective in objectives do
        if (progress[element] or 0) < objective.Goal then
            completed = false
            break
        end
    end

    playerClass:SetValues({ "QuestData", category, "Quests", questName }, {
        ObjectiveProgress = progress,
        Completed = completed
    })
    tryConvert(playerClass, playerClass:GetQuestData(category, questName))
end

function IneptStoneQuest.Bind(maid)
    local function bindPlayer(player, playerClass)
        if maid[player] then
            return
        end

        maid[player] = playerClass.OnDataChanged:Connect(function(_, path)
            if path[1] ~= "ItemData" then
                return
            end
            if path[2] and path[2] ~= "IneptStone" and path[2] ~= "PhilosophersStone" then
                return
            end
            IneptStoneQuest.Reconcile(playerClass)
        end)
        playerClass.Maid:GiveTask(function()
            maid[player] = nil
        end)
        IneptStoneQuest.Reconcile(playerClass)
    end

    local function bindGame(gameClass)
        if maid[gameClass] then
            return
        end
        local gameMaid = Maid.new()
        maid[gameClass] = gameMaid
        local completedAttempt

        gameMaid:GiveTask(gameClass.GameEnded:Connect(function(isVictory)
            if isVictory ~= true or completedAttempt == gameClass.AttemptID then
                return
            end
            completedAttempt = gameClass.AttemptID

            for _, player in gameClass:GetPlayers() do
                local gamePlayer = gameClass:GetGamePlayer(player)
                if not gamePlayer then
                    continue
                end
                IneptStoneQuest.OnStageCompleted(gamePlayer.PlayerClass, gamePlayer:GetEquippedUnits())
            end
        end))
        gameMaid:GiveTask(gameClass.Destroying:Once(function()
            maid[gameClass] = nil
        end))
    end

    -- Use the existing broadcasts, without registering another quest InvokeSelf handler.
    maid:GiveTask(Nodes.GAME_STARTED:Connect(bindGame))
    maid:GiveTask(Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(bindPlayer))
    maid:GiveTask(task.spawn(function()
        for _, gameClass in Nodes.GET_ACTIVE_GAMES:InvokeSelf() do
            bindGame(gameClass)
        end
    end))
end

return IneptStoneQuest
