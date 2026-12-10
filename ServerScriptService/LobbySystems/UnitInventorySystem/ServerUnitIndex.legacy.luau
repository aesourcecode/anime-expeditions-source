local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

type IndexType = "Unit" | "Equipment" | "Enemy" | "Fish"
const SHINY_STR = "_Shiny"
const _FORCE_INDEX_CHECK = 1

local function isValidIndexType(indexType: string): boolean
    if not table.find(Information.ValidIndexTypes, indexType) then
        return false
    end

    return true
end

local function getIndexString(itemName: string, extraData: {}?)
    local extraData = extraData or {}
    local shinyString = (extraData.Shiny and SHINY_STR or "")
    return itemName .. shinyString
end

local function addToIndex(player: Player, indexType: IndexType, itemName: string, extraData: {}?): boolean
    if not isValidIndexType(indexType) then
        return
    end
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    -- If indexing shiny unit, also index non-shiny
    local extraData = extraData or {}
    if extraData.Shiny then
        local nonShinyData = TableUtils.Copy(extraData, true)
        nonShinyData.Shiny = nil
        addToIndex(player, indexType, itemName, nonShinyData)
    end

    -- If indexing evolved unit, also index unevolved version(s)
    if indexType == "Unit" then
        local unevoUnit = Information.Evolutions:GetUnevolvedUnit(itemName)
        if unevoUnit then
            addToIndex(player, indexType, unevoUnit, extraData)
        end
    end

    local id = getIndexString(itemName, extraData)
    local currentIndex = playerClass:Get({ "Index", indexType, id })
    if currentIndex and indexType ~= "Fish" then
        return
    end

    local indexData = {
        Obtained = true,
        Claimed = false
    }

    -- If indexing a fish, record it's Quality & Length regardless
    if indexType == "Fish" then
        local catchCount = currentIndex and currentIndex.Count or 0
        indexData.Count = catchCount + 1

        if currentIndex then
            indexData.Quality = math.max(currentIndex.Quality or 0, extraData.Quality or 0)
            indexData.Length = math.max(currentIndex.Length or 0, extraData.Length or 0)
        else
            indexData.Quality = extraData.Quality
            indexData.Length = extraData.Length
        end
    end

    playerClass:ReconcileSet({ "Index", indexType, id }, indexData)
    Nodes.QUEST_REFRESH_STATE_OBJECTIVE:FireSelf(player, "IndexData")

    return true
end

local function getRewards(indexType: string, itemId: string, ...): {}
    if not isValidIndexType(indexType) then
        return
    end
    local categoryRewards = Information.IndexRewards[indexType]
    if not categoryRewards then
        return
    end

    -- IDK about this thing

    local isShiny = itemId:sub(-#SHINY_STR) == SHINY_STR
    local assetName = isShiny and itemId:sub(1, -#SHINY_STR - 1) or itemId
    local isEvolved = Information.Evolutions:IsEvolvedUnit(assetName)

    -- local splitName = string.split(itemId, "_") local assetName = splitName[1] local
    -- isShiny = splitName[2] == "Shiny" local isEvolved =
    -- Information.Evolutions:IsEvolvedUnit(assetName)

    local assetInfo = Information:GetAsset(assetName)
    if not assetInfo then
        warn(`Unable to find info for asset: {assetName}`)
        return {}
    end

    local rewards
    if assetInfo.Type == "Unit" then
        local rarity = assetInfo.Rarity
        rewards = categoryRewards[rarity]
    elseif assetInfo.Type == "Enemy" then
        local typeKey = assetInfo.TypeKey
        rewards = categoryRewards[typeKey]
    elseif assetInfo.Type == "Equipment" then
        local equipmentType = Information.Equipment:GetEquipmentType(assetName)
        rewards = categoryRewards[equipmentType]
    end

    if rewards then
        rewards = rewards[tostring(isShiny)]
    end
    if rewards then
        rewards = rewards[tostring(isEvolved)]
    end
    if not rewards then
        warn(`Unable to find rewards for {indexType} - {assetName}`)
    end
    return rewards or {}
end

local function getRewardSource(): Types.RewardSource
    return {
        SourceType = "Index"
    }
end

local function claim(player: Player, indexType: IndexType, itemName: string, extraData: {}?)
    if not isValidIndexType(indexType) then
        return
    end
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local itemId = getIndexString(itemName, extraData)
    local itemIndexData = playerClass:Get({ "Index", indexType, itemId })
    assert(itemIndexData, `Index data not found for {indexType} - {itemName}`)
    assert(not itemIndexData.Claimed, `Tried to claim index that already claimed`)

    if itemIndexData.Unclaimable then
        return
    end

    local rewards = getRewards(indexType, itemId) or {}
    if #rewards == 0 then
        playerClass:ReconcileSet({ "Index", indexType, itemId, "Unclaimable" }, true)
        return warn(`no rewards configured for {indexType} - {itemId}, marked Unclaimable`)
    end

    playerClass:ReconcileSet({ "Index", indexType, itemId, "Claimed" }, true)

    local source = getRewardSource()
    Nodes.GRANT_REWARDS:FireSelf(player, rewards, nil, source)
    playerClass:PromptObtainedRewardSlots(rewards)
    playerClass:IncrementQuestObjective("ClaimIndexReward", 1, {})
end

local function claimAll(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    if not playerClass:Debounce("IndexClaimAll", 1) then
        playerClass:SendWarning("Please wait before doing that again!")
        return
    end
    local source = getRewardSource()

    local totalRewards, claimCount = {}, 0
    for _, indexType in Information.ValidIndexTypes do
        local indexData = playerClass:Get({ "Index", indexType }) or {}

        for itemId, itemIndexData in indexData do
            if itemIndexData.Claimed or itemIndexData.Unclaimable then
                continue
            end
            local rewards = getRewards(indexType, itemId) or {}
            if #rewards == 0 then
                playerClass:ReconcileSet({ "Index", indexType, itemId, "Unclaimable" }, true)
                continue
            end
            playerClass:ReconcileSet({ "Index", indexType, itemId, "Claimed" }, true)
            claimCount += 1

            for _, reward in rewards do
                table.insert(totalRewards, reward)
            end
        end
    end

    if #totalRewards > 0 then
        Nodes.GRANT_REWARDS:FireSelf(player, Information:MergeRewardEntries(totalRewards), nil, source)
        playerClass:PromptObtainedRewardSlots(totalRewards)
        playerClass:IncrementQuestObjective("ClaimIndexReward", claimCount, {})
    end
end

local function get(player: Player, indexType: IndexType, itemName: string, extraData: {}?)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local itemId = getIndexString(itemName, extraData)
    return playerClass:Get({ "Index", indexType, itemId })
end

--[[
    7/27/26
    - Shiny units now also index their non-shiny versions
    - Evolved units now also index their unevolved versions
]]
local function indexNonShinyUnits(player: Player, playerClass: PlayerClasses.Class)
    if playerClass:Get({ "DataRepairs", "UnitIndex" }) == 1 then
        return
    end

    playerClass:Set({ "DataRepairs", "UnitIndex" }, 1)

    local unitIndexData = playerClass:Get({ "Index", "Unit" }) or {}
    for itemId in unitIndexData do
        local split = string.split(itemId, SHINY_STR)
        local nonShinyAsset = split[1]
        local isShiny = split[2] ~= nil

        if isShiny then
            local isNonShinyIndexed = unitIndexData[nonShinyAsset] ~= nil
            if not isNonShinyIndexed then
                addToIndex(player, "Unit", nonShinyAsset)
                continue
            end
        end

        local unevoUnit = Information.Evolutions:GetUnevolvedUnit(nonShinyAsset)
        if unevoUnit then
            addToIndex(player, "Unit", unevoUnit, { Shiny = isShiny })
        end
    end
end
Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(indexNonShinyUnits)

-- Server
Nodes.INDEX_CLAIM:Connect(claim)
Nodes.INDEX_CLAIM_ALL:Connect(claimAll)

Nodes.INDEX_ADD:IgnoreClient()
Nodes.INDEX_ADD:Connect(addToIndex)

Nodes.INDEX_GET:IgnoreClient()
Nodes.INDEX_GET:Connect(get)
