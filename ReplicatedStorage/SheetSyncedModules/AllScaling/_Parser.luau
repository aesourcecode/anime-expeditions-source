local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)

type MapScaling = Types.MapScaling & {
    MapInfo: {
        Gamemode: string,
        MapName: string?,
        ActName: string?,
        Difficulty: string?
    }
}

local formulaToKey = {
    ActScaling = "Act",
    MapScaling = "Map",
    DifficultyScaling = "Difficulty",
    MultiplayerScaling = "Multiplayer"
}

local baseHealthKeys = { "Basic 1", "Basic 2", "Elite 1", "Elite 2", "Elite 3", "Boss" }

return function(data: { [string]: {} }, sheetData)
    local info: { MapScaling } = {}

    local rows = sheetData.rows
    local currentEntry: MapScaling = nil
    print(data)

    for _, row in rows do
        if not row or not row.c then
            continue
        end

        local infoCells = {
            [1] = "Gamemode",
            [2] = "ChallengeType",
            [3] = "TrialType",
            [4] = "Type",
            [5] = "Map",
            [6] = "Act",
            [7] = "Difficulty",
            [8] = "BaseHealth",
            [9] = "Formula"
        }

        local function getValue(valueName: string)
            local index = table.find(infoCells, valueName)
            return index and row.c[index] or {}
        end

        local gamemodeCell = getValue("Gamemode")
        local challengeTypeCell = getValue("ChallengeType")
        local trialTypeCell = getValue("TrialType")
        local typeCell = getValue("Type")
        local mapCell = getValue("Map")
        local actCell = getValue("Act")
        local diffCell = getValue("Difficulty")
        local baseHPCell = getValue("BaseHealth")
        local formulaCell = getValue("Formula")

        local gamemodeName = gamemodeCell.v
        local formulaName = formulaCell.v
        local baseHPString: string? = baseHPCell.v

        if gamemodeName and gamemodeName ~= "" then
            currentEntry = {
                MapInfo = {
                    Gamemode = gamemodeName,
                    TrialUnit = trialTypeCell.v or nil,
                    Type = typeCell.v or nil,
                    ChallengeType = challengeTypeCell.v or nil,
                    MapName = mapCell.v or nil,
                    ActName = actCell.v or nil,
                    Difficulty = diffCell.v or nil
                },

                Act = {},
                Map = {},
                Difficulty = {},
                Multiplayer = {},
                WaveJump = {},
                WaveScaling = {},
                BaseHealth = {},
                ModifiersScaling = {}
            }

            if baseHPString then
                local enemyHealths = string.split(baseHPString, ",")
                for i, health in enemyHealths do
                    local enemyType = baseHealthKeys[i]
                    if enemyType then
                        currentEntry.BaseHealth[enemyType] = tonumber(health)
                    end
                end
            end

            table.insert(info, currentEntry)
        end

        if currentEntry and formulaName and formulaName ~= "" then
            local key = formulaToKey[formulaName] or formulaName

            -- Add to modifiers scaling
            if string.sub(key, 1, 3) == "Mod" then
                local valueCell = row.c[#infoCells + 1] or {}
                local modName = string.sub(key, 4)
                local modValue = tonumber(valueCell.v)
                if modName and modValue then
                    currentEntry.ModifiersScaling[modName] = modValue
                end
                continue
            end

            -- Add scaling entry
            if not currentEntry[key] then
                currentEntry[key] = {}
            end

            for col = #infoCells + 1, #infoCells + 20 do
                local cell = row.c[col] or {}
                local v = tonumber(cell.v)
                if v ~= nil then
                    table.insert(currentEntry[key], v)
                end
            end
        end
    end

    print(info)
    return info
end
