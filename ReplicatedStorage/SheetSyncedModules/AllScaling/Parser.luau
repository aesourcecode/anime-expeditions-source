local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))

local formulaToKey = {
    ActScaling = "Act",
    MapScaling = "Map",
    DifficultyScaling = "Difficulty",
    MultiplayerScaling = "Multiplayer"
}

local template = {
    Act = {},
    BaseHealth = {},
    Difficulty = {},
    Map = {},
    ModifiersScaling = {},
    Multiplayer = {},
    WaveJump = {},
    WaveScaling = {},
    EnemyHP = {},

    -- Expeditions
    CheckpointScaling = {},
    EliteNodeScaling = {},

    -- Boss Rush
    SecondsPerGate = {}
}

local order = {
    "Gamemode",
    "MapName",
    "ActName",
    "Difficulty",
    "Type"
}

local function getBaseHealth(values: {}): {}
    return {
        ["Basic 1"] = tonumber(values[1] or 1),
        ["Basic 2"] = tonumber(values[2] or 1),
        ["Elite 1"] = tonumber(values[3] or 1),
        ["Elite 2"] = tonumber(values[4] or 1),
        ["Elite 3"] = tonumber(values[5] or 1),
        ["Boss"] = tonumber(values[6] or 1)
    }
end

local function getEnemyHP(sheetKey: {}): {}
    local output = {}

    for i = 1, 10 do
        local value: string = sheetKey["Value" .. i]
        if value and typeof(value) == "table" then
            local enemyType, health = value[1], value[2]
            if enemyType and health then
                output[tostring(enemyType)] = tonumber(health)
            end
        end
    end

    return output
end

local function getFormulaValues(sheetKey: {}): {}
    local output = {}
    for i = 1, 10 do
        local value = sheetKey["Value" .. i]
        if value then
            table.insert(output, tonumber(value) or value)
        end
    end
    return output
end

local function getPath(mapInfo: {})
    local result = ""
    for _, key in order do
        result ..= mapInfo[key] or ""
    end
    return result
end

local function cloneTemplate()
    local new = {}
    for k, v in template do
        if type(v) == "table" then
            new[k] = table.clone(v)
        else
            new[k] = v
        end
    end
    return new
end

local function findPreviousPath(infoTable: {}, mapInfo: {})
    local search = table.clone(mapInfo)

    while true do
        local path = getPath(search)
        if infoTable[path] then
            return TableUtils.Copy(infoTable[path], true)
        end

        if search.ActName then
            search.ActName = nil
        elseif search.MapName then
            search.MapName = nil
        elseif search.Difficulty then
            search.Difficulty = nil
        elseif search.Type then
            search.Type = nil
        else
            break
        end
    end

    return cloneTemplate()
end

return function(data: { [string]: {} }, sheetData)
    local rawInfo = {}
    local finalInfo = {}
    local mapInfo = {}

    for _, sheetKey in data do
        -- Reset
        if sheetKey.Gamemode and mapInfo.Gamemode ~= sheetKey.Gamemode then
            table.clear(mapInfo)
        end

        -- Find new info
        mapInfo.Gamemode = sheetKey.Gamemode or mapInfo.Gamemode
        mapInfo.MapName = sheetKey.MapName or mapInfo.MapName
        mapInfo.ActName = sheetKey.ActName or mapInfo.ActName
        mapInfo.Difficulty = sheetKey.Difficulty or mapInfo.Difficulty
        mapInfo.Type = sheetKey.Type or sheetKey.TrialType or sheetKey.ChallengeType or mapInfo.Type

        local path = getPath(mapInfo)
        if not rawInfo[path] then
            local previousData = findPreviousPath(rawInfo, mapInfo)
            rawInfo[path] = previousData
        end

        if sheetKey["BaseHP"] then
            rawInfo[path].BaseHealth =
                TableUtils.Merge(rawInfo[path].BaseHealth or {}, getBaseHealth(sheetKey["BaseHP"]))
        end

        if sheetKey["Base Formula"] and string.sub(sheetKey["Base Formula"], 1, 3) ~= "Mod" then
            local formula = sheetKey["Base Formula"]
            local formulaName = formulaToKey[formula] or formula

            if formulaName == "EnemyHP" then
                local customEnemyHP = getEnemyHP(sheetKey)
                rawInfo[path].BaseHealth = TableUtils.Merge(rawInfo[path].BaseHealth or {}, customEnemyHP)
                for enemyType, health in customEnemyHP do
                    rawInfo[path]["EnemyHP"][enemyType] = health
                end
            else
                rawInfo[path][formulaName] = getFormulaValues(sheetKey)
            end
        end

        if sheetKey["Base Formula"] and string.sub(sheetKey["Base Formula"], 1, 3) == "Mod" then
            local key = sheetKey["Base Formula"]
            local modName = string.sub(key, 4)
            rawInfo[path].ModifiersScaling[modName] = tonumber(sheetKey.Value1) or sheetKey.Value1
        end

        rawInfo[path].MapInfo = table.clone(mapInfo)
    end

    for _, scaling in rawInfo do
        table.insert(finalInfo, scaling)
    end

    return finalInfo
end
