local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Gamemodes = require(script.Parent:WaitForChild("Gamemodes"))
local EnemyModifiers = require(script.Parent:WaitForChild("EnemyModifiers"))
const MapOrdering = require("@game/ReplicatedStorage/Shared/MapOrdering")

local MapData = {}
local Maps = {}

-- # Gamemode information
Maps.GamemodeTypes = Gamemodes

Maps.MapData = MapData
Maps.DefaultMaxPlayers = 4
Maps.IgnoreCompletionHistory = {
    "Challenge",
    -- "Tournament",
    "Sandbox"
}

Maps.PreviewInfo = {
    -- Story
    ["SchoolGrounds"] = {
        DisplayName = "School Grounds",
        PreviewImage = "rbxassetid://136243853078480",
        PreviewArt = "rbxassetid://75420103861216",
        PreviewArtOffset = Vector2.new(0, 120)
    },
    ["FlowerForest"] = {
        DisplayName = "Flower Forest",
        PreviewImage = "rbxassetid://138189758493806",
        PreviewArt = "rbxassetid://116038885097123",
        PreviewArtOffset = Vector2.new(0, 100)
    },
    ["Dressrosa"] = {
        DisplayName = "Rose Kingdom",
        PreviewImage = "rbxassetid://113094225287477",
        PreviewArt = "rbxassetid://94091031188950",
        PreviewArtOffset = Vector2.new(0, 160)
    },
    ["FairyKingForest"] = {
        DisplayName = "Fairy King Forest",
        PreviewImage = "rbxassetid://130018847888961",
        PreviewArt = "rbxassetid://134875460639078",
        PreviewArtOffset = Vector2.new(0, 60)
    },
    ["KingsTomb"] = {
        DisplayName = "King's Tomb",
        PreviewImage = "rbxassetid://137882317633128",
        PreviewArt = "rbxassetid://91046203981853",
        PreviewArtOffset = Vector2.new(0, 60)
    },
    ["WestCity"] = {
        DisplayName = "East Town",
        PreviewImage = "rbxassetid://127729565291548",
        PreviewArt = "rbxassetid://126021074296718",
        PreviewArtOffset = Vector2.new(0, 120)
    },
    ["RedLake"] = {
        DisplayName = "Crimson Shore",
        PreviewImage = "rbxassetid://90355399406184",
        PreviewArt = "rbxassetid://119176346556800",
        PreviewArtOffset = Vector2.new(0, 80)
    },
    ["FlamingMonastery"] = {
        DisplayName = "Flaming Monastery",
        PreviewImage = "rbxassetid://121090748612552",
        PreviewArt = "rbxassetid://139827085840903",
        PreviewArtOffset = Vector2.new(0, 80)
    },
    ["HuecoMundo"] = {
        DisplayName = "Hollow Desert",
        PreviewImage = "rbxassetid://123115697453672",
        PreviewArt = "rbxassetid://121857634178728",
        PreviewArtOffset = Vector2.new(0, 80)
    },

    -- Raid
    ["SpiritCity"] = {
        DisplayName = "Spirit City",
        PreviewImage = "rbxassetid://132747321333717",
        PreviewArt = "rbxassetid://127384472796385",
        PreviewArtOffset = Vector2.new(0, 80)
    },
    ["HillOfSwords"] = {
        DisplayName = "Snowy Castle",
        PreviewImage = "rbxassetid://116853310174105",
        PreviewArt = "rbxassetid://76716863415743",
        PreviewArtOffset = Vector2.new(0, 80)
    },

    -- Boss Rush
    ["BeniBossRush"] = {
        DisplayName = "District 7",
        PreviewImage = "rbxassetid://98499438769495",
        PreviewArt = "rbxassetid://90577484386612",
        PreviewArtOffset = Vector2.new(0, 80),

        FeaturedAsset = "BenimaruEVO"
    },

    -- Expedition
    ["SchoolGroundsExpedition"] = {
        DisplayName = "School Grounds",
        PreviewImage = "rbxassetid://94282354136950",
        PreviewArt = "rbxassetid://75420103861216",
        PreviewArtOffset = Vector2.new(0, 120)
    },
    ["FlowerForestExpedition"] = {
        DisplayName = "Flower Forest",
        PreviewImage = "rbxassetid://134764046197272",
        PreviewArt = "rbxassetid://116038885097123",
        PreviewArtOffset = Vector2.new(0, 100)
    },
    ["DressrosaExpedition"] = {
        DisplayName = "Rose Kingdom",
        PreviewImage = "rbxassetid://133315097639325",
        PreviewArt = "rbxassetid://94091031188950",
        PreviewArtOffset = Vector2.new(0, 160)
    },
    ["WestCityExpedition"] = {
        DisplayName = "East Town",
        PreviewImage = "rbxassetid://115619592478676",
        PreviewArt = "rbxassetid://126021074296718",
        PreviewArtOffset = Vector2.new(0, 120)
    },

    -- Events
    ["VillainInvasion"] = {
        DisplayName = "Crow Hideout",
        PreviewImage = "rbxassetid://135525007569564",
        PreviewArt = "rbxassetid://116500646841210",
        PreviewArtOffset = Vector2.new(0, 60)
    },
    ["Summer2026Event"] = {
        DisplayName = "Coral Kingdom",
        PreviewImage = "rbxassetid://135304118131054",
        PreviewArt = "rbxassetid://124779583620029",
        PreviewArtOffset = Vector2.new(0, 120)
    },
    ["KaijuEvent"] = {
        DisplayName = "Fractured District",
        PreviewImage = "rbxassetid://127813173854638",
        PreviewArt = "rbxassetid://100018404191661",
        PreviewArtOffset = Vector2.new(0, 80)
    },
    ["CthulhuEvent"] = {
        DisplayName = "Invaded Lobby",
        PreviewImage = "rbxassetid://71806010136738"
    },
    ["SoulFurnace"] = {
        DisplayName = "Soul Furnace",
        PreviewImage = "rbxassetid://106599975715343"
    },
    ["WinterGamemode"] = {
        DisplayName = "Winter"
    },

    -- Portals
    ["EnelPortalMap"] = {
        DisplayName = "Ancient Temple",
        PreviewImage = "rbxassetid://105419185409542",
        PreviewArt = "rbxassetid://103763897338743",
        PreviewArtOffset = Vector2.new(0, 60)
    },

    -- Rift
    ["StarrkRift"] = {
        DisplayName = "Fake Hometown",
        PreviewImage = "rbxassetid://97973458782885",
        PreviewArt = "rbxassetid://140109739971849",
        PreviewArtOffset = Vector2.new(0, 80)
    }
}

Maps.SandboxOrderedGamemodes = { "Story", "Portal", "Raid", "BossRush", "Event", "SoulFurnace" }

export type MapName = keyof<typeof(Maps.PreviewInfo)>
export type GameParams = {
    Gamemode: Gamemodes.Gamemode,
    MapName: MapName,
    ActName: string,
    Difficulty: string,
    ChallengeType: string?
}
export type ActData = {
    ProgressionIndex: number,
    Waves: {
        [number]: {}
    }
}
export type MapData = {
    MapType: Gamemodes.Gamemode,
    ProgressionIndex: number?,

    EnemyTypes: {
        [string]: {
            ModelName: string,
            DisplayName: string?
        }
    },
    Difficulties: { string },
    Acts: {
        [string]: ActData
    },
    ActProgression: {
        [number]: ActData
    }
}

function Maps:GetMapDisplayName(mapName: string): string
    local previewInfo = Maps.PreviewInfo[mapName] or {}
    return previewInfo.DisplayName or mapName
end

function Maps:GetMapDataFallback(mapName: string, gamemode: string?)
    if gamemode and MapData[gamemode] and MapData[gamemode][mapName] then
        return MapData[gamemode][mapName], gamemode
    end

    -- Prioritize these gamemodes first
    for _, gamemode in { "Story", "Raid", "Infinite", "Event", "Expedition" } do
        if MapData[gamemode] and MapData[gamemode][mapName] then
            return MapData[gamemode][mapName], gamemode
        end
    end
    for gamemode, _ in Maps.GamemodeTypes do
        if MapData[gamemode] and MapData[gamemode][mapName] then
            return MapData[gamemode][mapName], gamemode
        end
    end
end

function Maps:GetMapData(gamemode: string, mapName: string, noFallback: boolean?)
    if gamemode == "Tournament" then
        gamemode = "Infinite"
    end

    local foundMap = MapData[gamemode] and MapData[gamemode][mapName]
    local gamemodeInfo = self.GamemodeTypes[gamemode] or {}
    local fallbackMap = noFallback ~= true and not gamemodeInfo.RequireOwnMapData and self:GetMapDataFallback(mapName)
    local mapData = foundMap or fallbackMap

    -- Eclipse Event
    if gamemode == "EclipseEvent" then
        local EclipseEvent = require(script.Parent.Events.EclipseEvent :: any)
        mapData = EclipseEvent:GetTaggedMapData(mapName)
    end
    return mapData
end

function Maps:GetActData(gamemode: string, mapName: string, actName: string)
    local mapData = self:GetMapData(gamemode, mapName)
    if not mapData then
        return
    end

    if mapData.Acts then
        for act, actData in mapData.Acts do
            if act == actName then
                return actData
            end
        end
    else
        return mapData
    end
end

function Maps:GetAllMaps(): { [number]: string }
    local output = {}
    for gamemodeName, gamemodeMaps in Maps.MapData do
        for mapName in gamemodeMaps do
            if table.find(output, mapName) then
                continue
            end
            table.insert(output, mapName)
        end
    end
    return output
end

function Maps:GetAllGamemodes(): { [number]: string }
    local output = {}
    for gamemodeName in Maps.GamemodeTypes do
        if table.find(output, gamemodeName) then
            continue
        end
        table.insert(output, gamemodeName)
    end
    return output
end

function Maps:GetAllActNames(): { [number]: string }
    local output = {}
    for i = 1, 5 do
        table.insert(output, `Act {i}`)
    end
    return output
end

function Maps:GetAllActNumbers(): { [number]: string }
    local output = {}
    for i = 1, 5 do
        table.insert(output, i)
    end
    return output
end

function Maps:GetOrderedMaps(gamemode: string): { [number]: string }
    return MapOrdering.getOrderedMaps(MapData, gamemode)
end

function Maps:GetRandomMap(gamemode: string, seed: number?, blacklist: { string }?): string?
    gamemode = gamemode or "Infinite"

    local allMaps = self:GetOrderedMaps(gamemode)
    if not allMaps or not next(allMaps) then
        return
    end

    if blacklist then
        for _, mapName in blacklist do
            local index = table.find(allMaps, mapName)
            if index then
                table.remove(allMaps, index)
            end
        end
    end

    if #allMaps <= 0 then
        return
    end

    local random = Random.new(seed)
    return allMaps[random:NextInteger(1, #allMaps)]
end

function Maps:GetOrderedActs(gamemode: string, mapName: string): { [number]: string }
    local mapData = Maps:GetMapData(gamemode, mapName)

    if mapData then
        return mapData.ActProgression
    end
    return {}
end

function Maps:GetNextMapName(gamemode: string, mapName: string): string?
    local mapData = Maps:GetMapData(gamemode, mapName)
    local mapIndex = mapData.ProgressionIndex
    local orderedMaps = Maps:GetOrderedMaps(gamemode) or {}

    return orderedMaps[mapIndex + 1]
end

function Maps:GetNextActName(gamemode: string, mapName: string, actName: string): string?
    local mapData = Maps:GetMapData(gamemode, mapName) or {}
    local actData = Maps:GetActData(gamemode, mapName, actName) or {}
    local actIndex = actData.ProgressionIndex or 1
    local actProgression = mapData.ActProgression or {}

    return actProgression[actIndex + 1]
end

-- Returns the closest act the local player has unlocked
function Maps:GetClosestAllowedActName(
    completedMaps: {},
    gamemode: string?,
    mapName: string?,
    actName: string?,
    difficulty: string?
): string
    -- If exact act is unlocked, return passed act
    local isExactUnlocked = Maps:HasActUnlocked(completedMaps, gamemode, mapName, actName, difficulty)
    if isExactUnlocked then
        return actName
    end

    -- Find closest act
    local orderedActs = Maps:GetOrderedActs(gamemode, mapName)
    for actIndex = #orderedActs, 1, -1 do
        local actName = orderedActs[actIndex]
        local isUnlocked = Maps:HasActUnlocked(completedMaps, gamemode, mapName, actName, difficulty)
        if isUnlocked then
            return actName
        end
    end
    return orderedActs[1]
end

function Maps:GetActName(gamemode: string, mapName: string, actIndex: number): string?
    local mapData = Maps:GetMapData(gamemode, mapName)
    if not mapData then
        return
    end

    local actProgression = mapData.ActProgression
    local actName = actProgression and actProgression[actIndex]
    if actName then
        return actName
    end

    for name, actData in mapData.Acts or {} do
        if actData.ProgressionIndex == actIndex then
            return name
        end
    end
end

function Maps:GetBestScalingEntry(gameParams: GameParams): ({}?, number)
    local AllScaling = require(ReplicatedStorage.SheetSyncedModules.AllScaling)
    local params = gameParams or {}

    local bestEntry, bestScore = nil, -math.huge

    for _, entry in AllScaling do
        local info = entry.MapInfo
        if not info or info.Gamemode ~= params.Gamemode then
            continue
        end
        if info.Type and info.Type ~= params.Type then
            continue
        end

        local score = 0
        for key, value in params do
            if info[key] and tostring(info[key]) == tostring(value) then
                score += 1
            end

            if info[key] and tostring(info[key]) ~= tostring(value) then
                score -= 1
            end
        end

        if score > bestScore then
            bestScore = score
            bestEntry = entry
        end
    end

    return bestEntry, bestScore
end

function Maps:GetType(gameParams: GameParams)
    local params = gameParams or {}
    local possibleTypes = {
        params.Type,
        params.ChallengeType,
        params.Identifier and string.gsub(params.Identifier, "_%d+$", ""),
        params.TournamentId and string.gsub(params.TournamentId, "_%d+$", ""),
        params.TrialUnit,
        params.EventId,
        params.PortalData and params.PortalData.Asset
    }

    for _, value in possibleTypes do
        if value ~= nil then
            return value
        end
    end
end

function Maps:GetMapScaling(gameParams: GameParams)
    local params = gameParams or {}

    -- Base Map data
    local gamemode = params.Gamemode
    local mapName = params.MapName
    local actName = params.ActName
    local difficulty = params.Difficulty
    local specificType = self:GetType(gameParams)

    local mapData = Maps:GetMapData(gamemode, mapName)
    local actData = Maps:GetActData(gamemode, mapName, actName)

    -- try to use index otherwise just use names
    local mapName = (mapData and mapData.ProgressionIndex and tostring(mapData.ProgressionIndex)) or mapName -- string on sheet
    local actName = (actData and actData.ProgressionIndex and tostring(actData.ProgressionIndex)) or actName

    if gamemode == "BossRush" then
        actName = params.ActName
    end

    local gameInfo = {
        Gamemode = gamemode,
        MapName = mapName,
        ActName = actName,
        Difficulty = difficulty,
        Type = specificType
    }

    local scalingEntry = self:GetBestScalingEntry(gameInfo)
    return scalingEntry or (actData and actData.Scaling) or (mapData and mapData.Scaling)
end

function Maps:GetMapEnemyTypes(gamemode: string, mapName: string, baseType: string?): { [string]: true }
    local mapData = Maps:GetMapData(gamemode, mapName)
    local mapEnemyTypes = mapData.EnemyTypes
    local output = {}

    for enemyType, info in mapEnemyTypes do
        if not baseType or string.find(enemyType :: string, baseType) then
            output[enemyType] = true
        end
    end
    return output
end

function Maps:GetActEnemyTypes(gamemode: string, mapName: string, actName: string): { [string]: true }
    local actInfo = Maps:GetActData(gamemode, mapName, actName) or {}
    local waves = actInfo.Waves or {}
    local output = {}

    for waveIndex, enemyBatches in waves do
        for batchIndex, batchInfo in enemyBatches do
            local enemyType = batchInfo.Type
            if not enemyType then
                continue
            end

            output[enemyType] = true
        end
    end
    return output
end

function Maps:GetActEnemies(gamemode: string, mapName: string, actName: string): { [string]: true }
    local enemyTypes = Maps:GetActEnemyTypes(gamemode, mapName, actName)
    local mapData = Maps:GetMapData(gamemode, mapName)
    local output = {}

    for enemyType in enemyTypes do
        local typeInfo = mapData.EnemyTypes[enemyType] or {}
        local modelName = typeInfo.ModelName or "Basic"

        output[modelName] = true
    end
    return output
end

local function processEnemies(input: {}, enemyTypes: {}?, enemyModifiers: {}?): string?
    local enemyModifiers = enemyModifiers or {}
    local enemyTypes = enemyTypes or {}

    if input.Type then
        local modifiers = input.Modifiers or {}
        for _, modifier in modifiers do
            local modifierInfo = EnemyModifiers.List[modifier]
            if not modifierInfo or modifierInfo.Hidden then
                continue
            end

            enemyModifiers[modifier] = true
        end

        enemyTypes[input.Type] = true
    elseif type(next(input)) == "number" then
        for _, nestedInput in input do
            processEnemies(nestedInput, enemyTypes, enemyModifiers)
        end
    end
    return enemyTypes, enemyModifiers
end

-- Returns the passed act's enemy types and modifiers, in set format Accepts extra data
-- (i.e. GameClass.Parameters) for gamemodes with unique wave handling.
function Maps:GetEnemyInfoFromActData(actData: ActData?, extraData: {}?): ({ [string]: true }, { [string]: true })
    if not actData then
        return {}
    end

    local extraData = extraData or {}
    local toCheck = { actData.Waves }

    if actData.Factions then
        local activeFactions = extraData.Factions

        for faction, factionData in actData.Factions do
            if activeFactions and not table.find(activeFactions, faction) then
                continue
            end

            table.insert(toCheck, factionData.Waves)
        end
    end
    return processEnemies(toCheck)
end

function Maps:GetEnemiesFromMapData(
    mapData: MapData?,
    gamemode: string,
    mapName: string,
    actName: string
): { [string]: { string } }
    local mapData = mapData or Maps:GetMapData(gamemode, mapName)
    local output = {}

    if not mapData then
        return output
    end

    local toCheck = { mapData.EnemyTypes }

    if mapData.FactionEnemyTypes then
        local actIndex = table.find(mapData.ActProgression, actName)
        local faction = mapData.OrderedFactions[actIndex]
        table.insert(toCheck, mapData.FactionEnemyTypes[faction])
    end

    for _, enemyTypes in toCheck do
        for enemyType, enemyTypeInfo in enemyTypes do
            if not output[enemyType] then
                output[enemyType] = {}
            end

            local assetName = enemyTypeInfo.ModelName
            if not table.find(output[enemyType], assetName) then
                table.insert(output[enemyType], assetName)
            end
        end
    end
    for _, assets in output do
        table.sort(assets)
    end
    return output
end

function Maps:HasMapUnlocked(playerCompletedMaps: any, gamemode: string, mapName: string): boolean
    local playerCompletedMaps = playerCompletedMaps or {}
    local mapData = Maps:GetMapData(gamemode, mapName)
    if not mapData then
        warn(`Could not find mapdata for {mapName} - {gamemode}`)
        return false
    end

    local mapType = mapData.MapType
    local requiredIndex = mapData.ProgressionIndex
    local gamemodeMaps = MapData[gamemode] or {}
    local gamemodeCompletedMaps = playerCompletedMaps[gamemode] or {}

    if gamemode == "Mastery" or gamemode == "Infinite" then
        local orderedActs = Maps:GetOrderedActs("Story", mapName)
        local lastAct = orderedActs[#orderedActs]
        return Maps:HasMapCompleted(playerCompletedMaps, "Story", mapName, lastAct)
    end

    for mapName, mapInfo in gamemodeMaps do
        local progressionIndex = mapInfo.ProgressionIndex
        if not progressionIndex or progressionIndex > requiredIndex - 1 then
            continue
        end

        if not gamemodeCompletedMaps[mapName] then
            -- warn(`{mapName} is not in completed maps`)
            return false
        end

        local actProgression = mapInfo.ActProgression
        if actProgression and #actProgression > 0 then
            for actProgressionIndex, actName in actProgression do
                if not gamemodeCompletedMaps[mapName][actName] then
                    -- warn(`{actName} is not completed for {mapName} - {gamemode}`)
                    return false
                end
            end
        end
    end
    return true
end

function Maps:HasActUnlocked(
    playerCompletedMaps: any,
    gamemode: string,
    mapName: string,
    actName: string,
    difficulty: string
): boolean
    local playerCompletedMaps = playerCompletedMaps or {}
    local mapData = Maps:GetMapData(gamemode, mapName)
    if not mapData then
        return false
    end
    if mapData.Acts and not mapData.Acts[actName] then
        return false
    end
    if gamemode == "Challenge" then
        return Maps:HasMapCompleted(playerCompletedMaps, "Story", mapName, actName)
    end

    local actProgression = mapData.ActProgression or {}
    local actIndex = table.find(actProgression, actName) or 1
    if actIndex == 1 then
        return true
    end

    local previousAct = actProgression[actIndex - 1]
    return Maps:HasMapCompleted(playerCompletedMaps, gamemode, mapName, previousAct)
end

function Maps:HasMapCompleted(
    playerCompletedMaps: any,
    gamemode: string?,
    mapName: string?,
    actName: string?,
    difficulty: string?,
    extraData: {}?
): boolean
    local playerCompletedMaps = playerCompletedMaps or {}
    local toCheck = playerCompletedMaps

    for _, key in { gamemode, mapName, actName, difficulty } do
        toCheck = toCheck[key]

        if not toCheck then
            return false
        end
    end
    return true
end

local function isPositiveInteger(value: any): boolean
    return typeof(value) == "number" and value > 0 and value < math.huge and value % 1 == 0
end

local function isNonemptyArray(value: any): boolean
    if typeof(value) ~= "table" or next(value) == nil then
        return false
    end

    local count = 0
    for key in value do
        if not isPositiveInteger(key) then
            return false
        end
        count += 1
    end
    for index = 1, count do
        if rawget(value, index) == nil then
            return false
        end
    end
    return true
end

local function hasValidSandboxBatches(batches: any, enemyTypes: {}, depth: number): boolean
    if depth > 16 or not isNonemptyArray(batches) then
        return false
    end

    for _, batch in batches do
        if typeof(batch) ~= "table" then
            return false
        end
        if batch.Type ~= nil then
            if typeof(batch.Type) ~= "string" or typeof(enemyTypes[batch.Type]) ~= "table" then
                return false
            end
            if batch.Count ~= nil and not isPositiveInteger(batch.Count) then
                return false
            end
            if batch.Path ~= nil and not isPositiveInteger(batch.Path) then
                return false
            end
        elseif not hasValidSandboxBatches(batch, enemyTypes, depth + 1) then
            return false
        end
    end
    return true
end

-- Resolve the existing Sandbox wave policy without changing shared map tables.
function Maps:GetSandboxMapData(mapName: string): {}?
    local mapData = self:GetMapData("Sandbox", mapName, true) or self:GetMapDataFallback(mapName, "Infinite")
    if typeof(mapData) ~= "table" or typeof(mapData.EnemyTypes) ~= "table" then
        return nil
    end

    local waves
    if mapData.Acts == nil then
        waves = mapData.Waves
    elseif typeof(mapData.Acts) ~= "table" then
        return nil
    elseif mapData.Acts.Infinite ~= nil then
        local infiniteAct = mapData.Acts.Infinite
        if typeof(infiniteAct) ~= "table" then
            return nil
        end
        waves = infiniteAct.Waves
    else
        local actsCount = 0
        for _ in mapData.Acts do
            actsCount += 1
        end
        local act = mapData.Acts[`Act {actsCount}`] or mapData.Acts["Act 1"]
        if typeof(act) ~= "table" then
            return nil
        end
        waves = { act.Waves }
    end

    if not isNonemptyArray(waves) or not isNonemptyArray(waves[1]) then
        return nil
    end
    local waveCount = #waves[1]
    for _, group in waves do
        if typeof(group) ~= "table" then
            return nil
        end
        -- Later groups may omit a wave; Infinite falls back to the base group.
        for waveIndex, batches in group do
            if not isPositiveInteger(waveIndex) or waveIndex > waveCount then
                return nil
            end
            if not hasValidSandboxBatches(batches, mapData.EnemyTypes, 1) then
                return nil
            end
        end
    end

    return { MapData = mapData, Waves = waves }
end

function Maps:GetSandboxMaps(): { [string]: MapData }
    local Events = require(script.Parent:WaitForChild("Events"))
    local output = {}

    for _, gamemode in { "Story", "Portal", "Raid", "Sandbox", "Event", "BossRush", "SoulFurnace" } do
        local maps = Maps:GetOrderedMaps(gamemode)

        -- Override "Event" gamemode to show active event maps
        if gamemode == "Event" then
            maps = {}

            for event in Events do
                local mapPreviewInfo = Maps.PreviewInfo[event]
                if not mapPreviewInfo then
                    continue
                end
                print(event, mapPreviewInfo)

                table.insert(maps, event)
            end
        end

        for _, mapName in maps do
            if mapName == "CthulhuEvent" then
                continue
            end
            local mapPreviewInfo = Maps.PreviewInfo[mapName]
            if not mapPreviewInfo then
                continue
            end

            -- Explicit Sandbox modules take priority over the original map data.
            local mapData = Maps:GetMapData("Sandbox", mapName, true) or Maps:GetMapData(gamemode, mapName)

            if typeof(mapData) ~= "table" or typeof(mapData.MapType) ~= "string" then
                continue
            end
            if mapData.Acts ~= nil then
                if typeof(mapData.Acts) ~= "table" or typeof(mapData.ActProgression) ~= "table" then
                    continue
                end
                local defaultAct = mapData.ActProgression[1]
                if not defaultAct or typeof(mapData.Acts[defaultAct]) ~= "table" then
                    continue
                end
            end
            if not self:GetSandboxMapData(mapName) then
                continue
            end

            output[mapName] = mapData
        end
    end
    return output
end

function Maps:GetSandboxSelection(mapName: string, actName: string?): {}?
    if typeof(mapName) ~= "string" then
        return nil
    end
    if actName ~= nil and typeof(actName) ~= "string" then
        return nil
    end

    local mapInfo = self:GetSandboxMaps()[mapName]
    if not mapInfo then
        return nil
    end

    local actData = {}
    if mapInfo.Acts then
        if not actName or typeof(mapInfo.Acts[actName]) ~= "table" then
            return nil
        end
        actData = mapInfo.Acts[actName]
    elseif actName ~= nil then
        return nil
    end

    local selection = self:GetSandboxMapData(mapName)
    if not selection then
        return nil
    end
    selection.ActData = actData
    selection.MapType = mapInfo.MapType
    return selection
end

function Maps:SanitizeQueueData(queueData: {}): {}
    return {
        -- Stage
        Event = queueData.Event,
        EventId = queueData.EventId,

        MapName = queueData.MapName,
        ActName = queueData.ActName,
        Difficulty = queueData.Difficulty,
        Gamemode = queueData.Gamemode,

        -- Challenge
        ChallengeType = queueData.ChallengeType,
        ChallengeIndex = queueData.ChallengeIndex,

        -- Trial
        TrialUnit = queueData.TrialUnit,

        -- Portal
        PortalID = queueData.PortalID,
        PortalData = queueData.PortalData,
        PortalOwnerUserId = queueData.PortalOwnerUserId,

        -- Tournament
        TournamentId = queueData.TournamentId,

        -- Tower
        Floor = queueData.Floor,

        -- Expedition
        DifficultyLevel = queueData.DifficultyLevel,
        ExpeditionStage = queueData.ExpeditionStage,
        ExpeditionHostUserId = queueData.ExpeditionHostUserId,

        -- Rift
        RiftName = queueData.RiftName
    }
end

-- # Info Loading
function Maps:LoadMap(gamemode: string, mapName: string, mapData: {})
    MapData[gamemode][mapName] = mapData

    -- if mapData.MapName then if Maps.PreviewInfo[mapData.MapName] and not
    -- Maps.PreviewInfo[mapName] then Maps.PreviewInfo[mapName] =
    -- Maps.PreviewInfo[mapData.MapName] end end

    Nodes.MAP_LOADED:FireSelf(gamemode, mapName)
end

function Maps:LoadMapModule(gamemode: string, mapModule: ModuleScript)
    if not mapModule:IsA("ModuleScript") then
        return
    end

    local success, result = pcall(require, mapModule)
    if not success then
        warn(result)
        return
    end

    return Maps:LoadMap(gamemode, mapModule.Name, result)
end

function Maps:LoadGamemode(gamemodeFolder: Instance)
    local gamemode = gamemodeFolder.Name
    if not MapData[gamemode] then
        MapData[gamemode] = {}
    end

    for _, mapModule in gamemodeFolder:GetChildren() do
        Maps:LoadMapModule(gamemode, mapModule)
    end
    gamemodeFolder.ChildAdded:Connect(function(child)
        Maps:LoadMapModule(gamemode, child)
    end)
end

for _, gamemodeFolder in script:GetChildren() do
    Maps:LoadGamemode(gamemodeFolder)
end
script.ChildAdded:Connect(function(child)
    Maps:LoadGamemode(child)
end)

Nodes.LOAD_MAP:IgnoreClient()
Nodes.LOAD_MAP:Connect(function(...)
    Maps:LoadMap(...)
end)

Nodes.LOAD_MAPS:IgnoreClient()
Nodes.LOAD_MAPS:Connect(function(gamemode: string, maps: { [string]: {} })
    for mapName, mapData in maps do
        Maps:LoadMap(gamemode, mapName, mapData)
    end
end)

return Maps
