local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameClass = require("../Gameplay/ServerGameplay/GameClass")
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)

local CachedQuestMap

type MapName = string
type QuestMap = {
    [MapName]: { [string]: { Quest: string, Category: string } }
}

local function getScavengerHuntQuests(): QuestMap
    if CachedQuestMap then
        return CachedQuestMap
    end

    local questMap = {}

    for categoryName, categoryQuests in Information.Quests.Quests do
        for questName, questInfo in categoryQuests do
            local objectives = questInfo.Objectives or {}

            for objectiveIndex, objectiveInfo in objectives do
                if objectiveInfo.Type ~= "ScavengerHunt" then
                    continue
                end

                -- Search objective conditions for MapName and Asset
                local conditions = objectiveInfo.Conditions or {}
                local mapName, assetName

                for _, conditionInfo in conditions do
                    if conditionInfo.ValueName == "MapName" then
                        mapName = conditionInfo.Value
                    elseif conditionInfo.ValueName == "AssetName" then
                        assetName = conditionInfo.Value
                    end
                    if mapName and assetName then
                        break
                    end
                end

                if not mapName or not assetName then
                    warn(`Invalid ScavengerHunt quest {categoryName} {questName} {mapName} {assetName}`)
                    continue
                end

                -- Store into quest map for quick access
                local mapQuests = questMap[mapName]
                if not mapQuests then
                    mapQuests = {}
                    questMap[mapName] = mapQuests
                end

                mapQuests[categoryName .. questName .. objectiveIndex] = {
                    Quest = questName,
                    Category = categoryName,
                    AssetName = assetName
                }
            end
        end
    end

    CachedQuestMap = questMap
    return questMap
end

-- Returns whether the game has any players who have an active scavenger hunt quest on
-- that map.
local function getActiveHuntAssets(gameClass: GameClass.Class): { [string]: true }
    local questMap = getScavengerHuntQuests()
    local parameters = gameClass:GetParameters()
    local mapName = parameters.MapName
    local mapQuests = questMap[mapName]
    local output = {}

    if not mapQuests then
        return output
    end

    local mapClass = gameClass.MapClass
    local map = mapClass:GetMap()

    for _, info in mapQuests do
        local category, quest, assetName = info.Category, info.Quest, info.AssetName
        if output[assetName] then
            continue
        end

        -- Check if any players have quest
        local isQuestActive = false
        for player, gamePlayer in gameClass.GamePlayers do
            if gamePlayer.PlayerClass:HasQuest(category, quest) then
                isQuestActive = true
                break
            end
        end
        if isQuestActive then
            output[assetName] = true
        end
    end
    return output
end

local function setupMap(gameClass: GameClass.Class)
    gameClass.Maid.ScavengerHunt = nil

    local mapClass = gameClass.MapClass
    local map = mapClass:GetMap()
    -- The map may not have loaded yet, and MapLoaded runs this again once it has.
    if not map then
        return
    end
    local mapName = mapClass:GetMapName()
    local huntAssets = map:FindFirstChild("ScavengerHunt")

    local activeAssets = getActiveHuntAssets(gameClass) or {}
    local assetStates = {}

    if not huntAssets then
        if next(activeAssets) then
            warn(`scavenger hunt missing configured assets`)
        end
        return
    end

    local function setupAsset(asset: Instance, parentMaid: Maid.Class)
        local assetName = asset.Name
        local isActive = activeAssets[assetName]
        if assetStates[asset] == isActive then
            return
        end

        local maid = Maid.new()
        parentMaid[asset] = maid
        assetStates[asset] = isActive

        if isActive then
            -- Handle asset interaction
            if asset:GetAttribute("MaxActivationDistance") == nil then
                asset:SetAttribute("MaxActivationDistance", 16)
            end
            asset:SetAttribute("ActionText", "Find")
            asset:AddTag("Interactable")

            maid:GiveTask(function()
                if not map:IsDescendantOf(workspace) then
                    return
                end

                asset:SetAttribute("ActionText", nil)
                asset:RemoveTag("Interactable")
            end)

            maid:GiveTask(Nodes.INTERACTABLE_TRIGGERED:Connect(function(player: Player, foundAsset: unknown)
                if foundAsset ~= asset then
                    return
                end

                local gamePlayerClass = gameClass:GetGamePlayer(player)
                if not gamePlayerClass then
                    return
                end
                if not gamePlayerClass.PlayerClass:Debounce("ScavengerHunt", 1) then
                    return
                end

                Nodes.SCAVENGER_HUNT_ASSET_FOUND:FireClient(player, foundAsset)
                gamePlayerClass.PlayerClass:IncrementQuestObjective("ScavengerHunt", 1, {
                    AssetName = assetName,
                    MapName = mapName
                })
            end))
        else
            -- Unparent to hide inactive hunt assets
            asset.Parent = nil

            maid:GiveTask(function()
                if not map:IsDescendantOf(workspace) then
                    return
                end
                asset.Parent = huntAssets
            end)
        end
    end

    local maid = Maid.new()
    gameClass.Maid.ScavengerHunt = maid

    for _, asset in huntAssets:GetChildren() do
        setupAsset(asset, maid)
    end

    gameClass.GamePlayerAdded:Connect(function(player: Player)
        activeAssets = getActiveHuntAssets(gameClass) or {}

        for _, asset in huntAssets:GetChildren() do
            setupAsset(asset, maid)
        end
    end)
end

local function hookGame(gameClass: GameClass.Class)
    local mapClass = gameClass.MapClass

    setupMap(gameClass)
    mapClass.MapLoaded:Connect(function()
        setupMap(gameClass)
    end)
end

Nodes.GAME_STARTED:Connect(hookGame)

for _, gameClass in Nodes.GET_ACTIVE_GAMES:InvokeSelf() do
    task.spawn(hookGame, gameClass)
end
