local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local QueueDataProcessor = require(Package.Components.Processors.QueueData)
local Components = {}

local EnemyTypeOrder = {
    Basic = 3,
    Elite = 2,
    Boss = 1
}

local function filterBosses(enemyTypes: { [string]: true })
    local output = {}

    for enemyType in enemyTypes do
        if string.find(enemyType, "Boss") then
            output[enemyType] = true
        end
    end
    return output
end

local function splitEnemyType(input: string)
    local index = string.find(input, "%s")
    if index then
        return string.sub(input, 1, index - 1), index
    end
    return input, 1
end

local function orderEnemyTypes(enemyTypes: { [string]: any })
    local output = {}

    for enemyType in enemyTypes do
        table.insert(output, enemyType)
    end
    table.sort(output, function(a, b)
        local typeA, indexA = splitEnemyType(a)
        local typeB, indexB = splitEnemyType(b)

        local orderA = EnemyTypeOrder[typeA] or math.huge
        local orderB = EnemyTypeOrder[typeB] or math.huge
        if orderA ~= orderB then
            return orderA < orderB
        end
        if indexA ~= indexB then
            return indexA < indexB
        end
        return a < b
    end)
    return output
end

local function orderModifiers(modifiers: { [string]: any })
    local output = {}
    for modifier in modifiers do
        table.insert(output, modifier)
    end
    table.sort(output)
    return output
end

local function processor(scope: Fusion.Scope, mapStates: QueueDataProcessor.State)
    local scope = innerScope(scope, Fusion, State, Components)
    local waves = mapStates.Waves

    local gameParameters = scope:Freeze(Shared.GameStates.Parameters)

    -- Encounter extensions can swap a boss model in the current match (4th Gate bosses).
    -- Only the boss list uses this; the enemy index keeps the authored enemies.
    local encounterEnemyTypes = scope:KeyOf(Dependencies.GameState, "EncounterEnemyTypes")
    local bossMapInfo = scope:Computed(function(use)
        local mapInfo = use(mapStates.MapInfo)
        local overrides = use(encounterEnemyTypes)
        local parameters = use(gameParameters) or {}
        local gamemode = use(mapStates.Gamemode)
        local mapName = use(mapStates.MapName)
        if type(overrides) ~= "table" or next(overrides) == nil then
            return mapInfo
        end
        if parameters.MapName ~= mapName or parameters.Gamemode ~= gamemode then
            return mapInfo
        end
        if parameters.ActName ~= use(mapStates.ActName) then
            return mapInfo
        end

        local baseInfo = mapInfo or Dependencies.Information.Maps:GetMapData(gamemode, mapName) or {}
        return Utils.merge(baseInfo, {
            EnemyTypes = Utils.merge(baseInfo.EnemyTypes or {}, overrides)
        })
    end)

    local currentNode = scope:KeyOf(Dependencies.GameState, "CurrentNode")
    local gameStatus = scope:KeyOf(Dependencies.GameState, "Status")

    local stageValues = scope:Computed(function(use, scope: typeof(scope))
        local actInfo = use(mapStates.ActInfo)
        local gameParameters = use(gameParameters)
        local enemyTypes, enemyModifiers =
            Dependencies.Information.Maps:GetEnemyInfoFromActData(actInfo, gameParameters)
        local mapInfo = use(mapStates.MapInfo) or {}
        local parameters = gameParameters or {}
        local status = use(gameStatus)
        local node = use(currentNode)
        local isCurrentExpedition = parameters.Gamemode == "Expedition"
            and use(mapStates.Gamemode) == "Expedition"
            and parameters.MapName == use(mapStates.MapName)
            and parameters.ActName == use(mapStates.ActName)
        if isCurrentExpedition and node and node.Node == status and (status == "Defense" or status == "Elite") then
            local nodeWaves = if status == "Elite" then mapInfo.EliteWaves else mapInfo.DefenseWaves
            local _, nodeModifiers = Dependencies.Information.Maps:GetEnemyInfoFromActData({
                Waves = nodeWaves or use(waves)
            }, parameters)
            enemyModifiers = nodeModifiers or {}
            for _, modifier in node.Modifiers or {} do
                local modifierInfo = Dependencies.Information.EnemyModifiers.List[modifier]
                if modifierInfo and not modifierInfo.Hidden then
                    enemyModifiers[modifier] = true
                end
            end
        end
        if use(mapStates.Gamemode) == "Expedition" then
            local expeditionTypes = Dependencies.Information.Maps:GetEnemyInfoFromActData({
                Waves = { mapInfo.DefenseWaves or {}, mapInfo.EliteWaves or {}, mapInfo.BossWaves or {} }
            }, parameters)
            for enemyType in expeditionTypes do
                enemyTypes[enemyType] = true
            end
            -- The final checkpoint boss is spawned directly rather than from waves.
            if mapInfo.EnemyTypes and mapInfo.EnemyTypes["Boss C1"] then
                enemyTypes["Boss C1"] = true
            end
        end
        for _, enemyType in mapInfo.PreviewEnemyTypes or {} do
            enemyTypes[enemyType] = true
        end

        return {
            EnemyTypes = enemyTypes,
            Modifiers = enemyModifiers
        }
    end)

    local enemyTypes = scope:KeyOf(stageValues, "EnemyTypes")
    local enemyModifiers = scope:KeyOf(stageValues, "Modifiers")
    local bossTypes = scope:Output(filterBosses, enemyTypes)
    local gameModifiers = Dependencies.GameModifiers

    local orderedTypes = scope:Output(orderEnemyTypes, enemyTypes)
    local orderedBossTypes = scope:Output(orderEnemyTypes, bossTypes)
    local orderedEnemyModifiers = scope:Output(orderModifiers, enemyModifiers)
    local orderedGameModifiers = scope:Output(orderModifiers, gameModifiers)

    local enemyAssetNames = scope:Computed(function(use, scope: typeof(scope))
        local gamemode = use(mapStates.Gamemode)
        local mapName = use(mapStates.MapName)
        local actName = use(mapStates.ActName)
        local mapInfo = use(mapStates.MapInfo)
        return Dependencies.Information.Maps:GetEnemiesFromMapData(mapInfo, gamemode, mapName, actName)
    end)
    local bossAssetNames = scope:Computed(function(use, scope: typeof(scope))
        local gamemode = use(mapStates.Gamemode)
        local mapName = use(mapStates.MapName)
        local actName = use(mapStates.ActName)
        local mapInfo = use(bossMapInfo)
        return Dependencies.Information.Maps:GetEnemiesFromMapData(mapInfo, gamemode, mapName, actName)
    end)
    local orderedAssets = scope:Computed(function(use)
        local orderedTypes = use(orderedTypes) or {}
        local enemyAssetNames = use(enemyAssetNames) or {}
        local output = {}

        for _, enemyType in orderedTypes do
            local typeEnemies = enemyAssetNames[enemyType] or {}

            for _, assetName in typeEnemies do
                if table.find(output, assetName) then
                    continue
                end
                table.insert(output, assetName)
            end
        end
        return output
    end)
    local orderedBossAssets = scope:Computed(function(use)
        local orderedBossTypes = use(orderedBossTypes) or {}
        local enemyAssetNames = use(bossAssetNames) or {}
        local output = {}

        for _, bossType in orderedBossTypes do
            local typeEnemies = enemyAssetNames[bossType] or {}

            for _, assetName in typeEnemies do
                if table.find(output, assetName) then
                    continue
                end
                table.insert(output, assetName)
            end
        end
        return output
    end)

    -- Boss cards retain their stage role even when several roles share one model.
    local bossAssetInfo = scope:Computed(function(use)
        local output = {}
        local mapInfo = use(bossMapInfo) or {}
        local definitions = mapInfo.EnemyTypes or {}
        local assetNames = use(bossAssetNames) or {}
        for _, enemyType in use(orderedBossTypes) or {} do
            local definition = definitions[enemyType] or {}
            for _, assetName in assetNames[enemyType] or {} do
                if output[assetName] then
                    continue
                end
                output[assetName] = {
                    DisplayName = definition.DisplayName,
                    EnemyType = enemyType,
                    TypeKey = "Boss",
                    Rarity = Dependencies.Information.Enemies:GetRarity(enemyType)
                }
            end
        end
        return output
    end)

    local enemyCount = scope:Length(orderedAssets)
    local bossCount = scope:Length(orderedBossAssets)
    local enemyModifierCount = scope:Length(enemyModifiers)
    local gameModifierCount = scope:Length(gameModifiers)

    -- Rewards
    local droppedRewards = scope:KeyOf(Dependencies.GamePlayerState, "DroppedRewards")
    local winRewards = scope:KeyOf(Dependencies.GamePlayerState, "WinRewards")
    local riftRewards = scope:Computed(function(use)
        local parameters = use(mapStates.QueueData) or {}
        local riftName = parameters.RiftName
        if type(riftName) ~= "string" or riftName == "" then
            return {}
        end

        return Dependencies.Information.StageDrops:GetDrops(Utils.merge(parameters, {
            Gamemode = riftName
        }))
    end)
    local rewards = scope:Output(Utils.extend, mapStates.Rewards, riftRewards, winRewards)
    local hasDroppedRewards = scope:IsFilled(droppedRewards)
    local hasRewards = scope:IsFilled(rewards)

    return {
        Waves = waves,
        EnemyTypes = enemyTypes,
        EnemyModifiers = enemyModifiers,
        GameModifiers = gameModifiers,
        BossTypes = bossTypes,
        DroppedRewards = droppedRewards,
        Rewards = rewards,

        OrderedTypes = orderedTypes,
        OrderedBossTypes = orderedBossTypes,
        OrderedAssets = orderedAssets,
        OrderedBossAssets = orderedBossAssets,
        BossAssetInfo = bossAssetInfo,
        OrderedEnemyModifiers = orderedEnemyModifiers,
        OrderedGameModifiers = orderedGameModifiers,

        EnemyCount = enemyCount,
        BossCount = bossCount,
        EnemyModifierCount = enemyModifierCount,
        GameModifierCount = gameModifierCount,
        HasDroppedRewards = hasDroppedRewards,
        HasRewards = hasRewards
    }
end

export type State = typeof(processor())
return processor
