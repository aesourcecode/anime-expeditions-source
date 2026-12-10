local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local StageEntryItems = require(Package.Content.StageEntryItems)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

export type Properties = Types.QueueData & {
    MapInfo: Fusion.UsedAs<{}>?,
    PlayerData: Fusion.UsedAs<{}>?,
    ActInfo: Fusion.UsedAs<{}>?,
    ShowCompletedRewards: Fusion.UsedAs<boolean>?
}

local function hasCustomActUnlock(
    unlockedActs: {},
    gamemode: string,
    mapName: string,
    actName: string,
    actInfo: {}?
): boolean
    if not actInfo or not actInfo.RequiresUnlock then
        return true
    end

    local gamemodeUnlocks = unlockedActs[gamemode]
    local mapUnlocks = gamemodeUnlocks and gamemodeUnlocks[mapName]
    return not not (mapUnlocks and mapUnlocks[actName])
end

local function processor(scope: Fusion.Scope, props: Fusion.UsedAs<Properties>)
    local scope = innerScope(scope, Fusion, State)

    local playerData = scope:TKeyOf(props, { "PlayerData" }, Dependencies.PlayerData)
    local mapName = scope:KeyOf(props, "MapName")
    local actName = scope:KeyOf(props, "ActName")
    local difficulty = scope:KeyOf(props, "Difficulty")
    local gamemode = scope:KeyOf(props, "Gamemode")

    local gamemodeInfo = scope:KeyOf(Dependencies.Information.Maps, "GamemodeTypes", gamemode)
    local mapInfo = scope:TKeyOf(
        props,
        { "MapInfo" },
        scope:Computed(function(use, scope: typeof(scope))
            local gamemode = use(gamemode)
            local mapName = use(mapName)
            return Dependencies.Information.Maps:GetMapData(gamemode, mapName)
        end)
    )
    local actInfo = scope:TKeyOf(
        props,
        { "ActInfo" },
        scope:Computed(function(use, scope: typeof(scope))
            local gamemode = use(gamemode)
            local mapName = use(mapName)
            local actName = use(actName)
            return Dependencies.Information.Maps:GetActData(gamemode, mapName, actName)
        end)
    )
    local entryItem = scope:Computed(function(use)
        for item, queue in StageEntryItems do
            if queue.Gamemode == use(gamemode) and queue.MapName == use(mapName) and queue.ActName == use(actName) then
                return item
            end
        end
    end)
    local entryItemAmount = scope:TKeyOf(playerData, { "ItemData", entryItem, "Amount" }, 0)
    local hasEntryItem = scope:Computed(function(use)
        return not use(entryItem) or use(entryItemAmount) >= 1
    end)
    local entryItemName = scope:Computed(function(use)
        local item = use(entryItem)
        local info = item and Dependencies.Information:GetAsset(item)
        return info and info.DisplayName or item
    end)
    local entryRequirement = {
        Item = entryItem,
        HasRequirement = scope:IsValid(entryItem),
        HasSufficient = hasEntryItem,
        OwnedAmount = entryItemAmount,
        Requirement = scope:Computed(function(use)
            local name = use(entryItemName)
            return name and `Each player needs 1 {name}.\nConsumed when the raid starts.` or ""
        end)
    }
    local acts = scope:Computed(function(use)
        local mapData = use(mapInfo)
        local progression = mapData and mapData.ActProgression or {}
        local shownActs = table.clone(progression)
        for _, queue in StageEntryItems do
            if
                queue.Gamemode == use(gamemode)
                and queue.MapName == use(mapName)
                and mapData
                and mapData.Acts
                and mapData.Acts[queue.ActName]
                and not table.find(shownActs, queue.ActName)
            then
                table.insert(shownActs, queue.ActName)
            end
        end
        return shownActs
    end)
    local actCount = scope:Length(acts)
    local hasActs = scope:IsGreaterThan(actCount, 1)
    local _hasActInfo = scope:IsValid(actInfo)

    -- Display Info
    local basePreviewInfo = scope:KeyOf(Dependencies.Information.Maps, "PreviewInfo", mapName)
    local mapPreviewInfo = scope:KeyOf(mapInfo, "PreviewInfo")
    local previewInfo = scope:Output(Utils.merge, basePreviewInfo, mapPreviewInfo)
    local assignedGamemodeDisplayName = scope:KeyOf(props, "GamemodeDisplayName")
    local previewGamemodeDisplayName = scope:TKeyOf(
        previewInfo,
        { "GamemodeDisplayName" },
        scope:Switch(gamemode)(Constants.GamemodeDisplayNames, gamemode)
    )
    local gamemodeDisplayName = scope:Computed(function(use)
        local assignedName = use(assignedGamemodeDisplayName)
        if type(assignedName) == "string" and assignedName ~= "" then
            return assignedName
        end
        return use(previewGamemodeDisplayName)
    end)
    local gamemodeGradient =
        scope:TKeyOf(previewInfo, { "GamemodeGradient" }, scope:Switch(gamemode)(Constants.GamemodeGradients))

    local displayName = scope:TKeyOf(previewInfo, { "DisplayName" }, mapName)
    local label = scope:Computed(function(use, scope: typeof(scope))
        local mapName = use(displayName)
        local actName = use(actName)
        local gamemode = use(gamemodeDisplayName)

        if actName and use(hasActs) and gamemode ~= "Sandbox" then
            return `{mapName} - {actName}`
        elseif gamemode and gamemode ~= "Story" and gamemode ~= mapName then
            return `{mapName} - {gamemode}`
        end
        return mapName
    end)
    local difficultyLabel = scope:Output(string.format, "%s Mode", difficulty)

    -- Completion
    local playerCompletedMaps = scope:KeyOf(playerData, "CompletedMaps")
    local isMapCompleted = scope:Computed(function(use, scope: typeof(scope))
        local Information = use(Dependencies.Information)
        local Maps = Information.Maps or {}
        if Maps.HasMapCompleted then
            local playerCompletedMaps = use(playerCompletedMaps) or {}
            local gamemode = use(gamemode)
            local mapName = use(mapName)
            local actName = use(actName)
            local difficulty = use(difficulty)

            return Maps:HasMapCompleted(playerCompletedMaps, gamemode, mapName, actName, difficulty)
        end
        return false
    end)

    local completedActs = scope:KeyOf(playerCompletedMaps, gamemode, mapName)
    local clearedActs = scope:Computed(function(use, scope: typeof(scope))
        local completedActs = use(completedActs) or {}
        local actName = use(actName)
        local acts = use(acts)

        for actIndex, actName in acts do
            if not completedActs[actName] then
                return actIndex - 1
            end
        end
        return #acts
    end)
    local mapCompletion = scope:Computed(function(use, scope: typeof(scope))
        local clearedActs = use(clearedActs) or 0
        local actCount = use(actCount) or 1
        return clearedActs / math.max(actCount, 1)
    end)
    local completionData = scope:KeyOf(
        playerCompletedMaps,
        scope:Fallback(gamemode, "Any"),
        scope:Fallback(mapName, "Any"),
        scope:Fallback(actName, "Any"),
        scope:Fallback(difficulty, "Any")
    )

    -- Player Access
    local playerUnlockedActs = scope:KeyOf(playerData, "UnlockedActs")
    local requiresMapProgression = scope:KeyOf(gamemodeInfo, "RequiresMapProgression")
    local isMapUnlocked = scope:Computed(function(use, scope: typeof(scope))
        local Information = use(Dependencies.Information)
        local Maps = Information.Maps or {}

        if use(requiresMapProgression) and Maps.HasMapUnlocked then
            local playerCompletedMaps = use(playerCompletedMaps) or {}
            local gamemode = use(gamemode)
            local mapName = use(mapName)
            return Maps:HasMapUnlocked(playerCompletedMaps, gamemode, mapName)
        end
        return true
    end)
    local requiresActProgression = scope:KeyOf(gamemodeInfo, "RequiresActProgression")
    local isActUnlocked = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasEntryItem) then
            return false
        end
        if
            not hasCustomActUnlock(
                use(playerUnlockedActs) or {},
                use(gamemode),
                use(mapName),
                use(actName),
                use(actInfo)
            )
        then
            return false
        end

        local Information = use(Dependencies.Information)
        local Maps = Information.Maps or {}

        if use(requiresActProgression) and Maps.HasActUnlocked then
            local playerCompletedMaps = use(playerCompletedMaps) or {}
            local gamemode = use(gamemode)
            local mapName = use(mapName)
            local actName = use(actName)
            local difficulty = use(difficulty)
            return Maps:HasActUnlocked(playerCompletedMaps, gamemode, mapName, actName, difficulty)
        end
        return true
    end)

    local listedActIndex = scope:Output(table.find, acts, actName)
    local actIndex = scope:Computed(function(use)
        local listedActIndex = use(listedActIndex)
        if listedActIndex then
            return listedActIndex
        end
        local actInfo = use(actInfo)
        return actInfo and actInfo.ProgressionIndex
    end)
    local isFirstActEntryOnly = scope:KeyOf(gamemodeInfo, "FirstActEntryOnly")
    local isEntryAllowed = scope:Computed(function(use, scope: typeof(scope))
        if not use(isMapUnlocked) or not use(isActUnlocked) then
            return false
        end
        if use(isFirstActEntryOnly) then
            if use(actIndex) ~= 1 then
                return false
            end
        end
        return true
    end)

    -- Results navigation checks custom unlocks independently of completion replication.
    local isNextStageUnlocked = scope:Computed(function(use, scope: typeof(scope))
        local Maps = use(Dependencies.Information).Maps
        local gamemode = use(gamemode)
        local currentMapInfo = use(mapInfo)
        if not currentMapInfo then
            return true
        end

        local nextMapName = use(mapName)
        local nextActName = Maps:GetNextActName(gamemode, nextMapName, use(actName))

        if not nextActName then
            if not currentMapInfo.ProgressionIndex then
                return true
            end
            nextMapName = Maps:GetNextMapName(gamemode, nextMapName)
            if not nextMapName then
                return true
            end
            nextActName = Maps:GetActName(gamemode, nextMapName, 1)
        end

        local nextActInfo = Maps:GetActData(gamemode, nextMapName, nextActName)
        return hasCustomActUnlock(use(playerUnlockedActs) or {}, gamemode, nextMapName, nextActName, nextActInfo)
    end)

    -- Rewards
    local showCompletedRewards = scope:KeyOf(props, "ShowCompletedRewards")
    local rewards = scope:Computed(function(use, scope: typeof(scope))
        local gamemode = use(gamemode)
        local mapName = use(mapName)
        local actName = use(actName)
        local difficulty = use(difficulty)
        local isMapCompleted = use(showCompletedRewards) or use(isMapCompleted)

        local queueData = {
            Gamemode = gamemode,
            MapName = mapName,
            ActName = actName,
            Difficulty = difficulty
        }
        return Dependencies.Information.StageDrops:GetDisplayedDrops(queueData, {
            HasCompletedMap = isMapCompleted,
            PreviewWaveDrops = true
        })
    end)
    local assetBuffs = scope:KeyOf(mapInfo, "AssetBuffs")
    local hasRewards = scope:IsFilled(rewards)
    local hasAssetBuffs = scope:IsFilled(assetBuffs)

    -- Star Mission
    local starMissionKey = scope:Computed(function(use, scope: typeof(scope))
        local gamemode = use(gamemode)
        local mapName = use(mapName)
        local difficulty = use(difficulty)
        local actIndex = use(actIndex) or 1
        return `{gamemode}{mapName}{difficulty}Act{actIndex}Star`
    end)
    local starCount = scope:Computed(function(use, scope: typeof(scope))
        local starMissionKey = use(starMissionKey) or ""

        for index = 1, 100 do
            if not Dependencies.Information.Quests:GetQuestInfo("Star", starMissionKey .. index) then
                return index - 1
            end
        end
        return 0
    end)

    local queueData = scope:Computed(function(use)
        local props = use(props) or {}
        return {
            Gamemode = use(props.Gamemode),
            MapName = use(props.MapName),
            ActName = use(props.ActName),
            Difficulty = use(props.Difficulty),
            ChallengeType = use(props.ChallengeType),
            ChallengeIndex = use(props.ChallengeIndex)
        }
    end)

    return {
        DisplayName = displayName,
        Label = label,
        QueueData = queueData,
        MapName = mapName,
        ActName = actName,
        ActIndex = actIndex,
        Difficulty = difficulty,
        DifficultyLabel = difficultyLabel,
        Gamemode = gamemode,
        GamemodeDisplayName = gamemodeDisplayName,
        GamemodeGradient = gamemodeGradient,

        MapInfo = mapInfo,
        MapType = scope:KeyOf(mapInfo, "MapType"),
        ProgressionIndex = scope:KeyOf(mapInfo, "ProgressionIndex"),

        PreviewInfo = previewInfo,
        PreviewImage = scope:KeyOf(previewInfo, "PreviewImage"),
        PreviewArt = scope:KeyOf(previewInfo, "PreviewArt"),
        PreviewArtOffset = scope:KeyOf(previewInfo, "PreviewArtOffset"),
        Difficulties = scope:KeyOf(mapInfo, "Difficulties"),
        DifficultyGradient = scope:TKeyOf(Colors.Gradients, { difficulty }, Colors.Gradients.SolidWhite),
        GameModifiers = scope:KeyOf(mapInfo, "Modifiers"),
        EnemyResistances = scope:KeyOf(mapInfo, "Resistances"),
        AssetBuffs = assetBuffs,
        HasAssetBuffs = hasAssetBuffs,

        ActInfo = actInfo,
        Waves = scope:TKeyOf(mapInfo, { "Waves" }, scope:KeyOf(actInfo, "Waves")),

        EntryRequirement = entryRequirement,
        EntryItemName = entryItemName,
        PlayerData = playerData,
        Acts = acts,
        HasActs = hasActs,
        ActCount = actCount,
        ClearedActs = clearedActs,
        Completion = mapCompletion,
        NextAllowed = scope:KeyOf(gamemodeInfo, "NextAllowed"),
        NextStageUnlocked = isNextStageUnlocked,
        MapUnlocked = isMapUnlocked,
        ActUnlocked = isActUnlocked,
        EntryAllowed = isEntryAllowed,
        Unlocked = scope:And(isMapUnlocked, isActUnlocked),
        Cleared = isMapCompleted,
        FastestTime = scope:KeyOf(completionData, "FastestTime"),
        HighestWave = scope:KeyOf(completionData, "HighestWave"),
        ClearCount = scope:KeyOf(completionData, "ClearCount"),

        Rewards = rewards,
        HasRewards = hasRewards,
        StarMissionKey = starMissionKey,
        StarMissionCount = starCount,

        CompletedMaps = playerCompletedMaps
    }
end

export type State = typeof(processor())
return processor
