local MapData = {}

local Maps = {}

Maps.MapData = MapData

-- # Gamemode information
Maps.GamemodeTypes = {
    ["Story"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,

        RequiresMapProgression = true,
        QueueDurationBeforeDestroy = 60,

        RequiredMapType = "Story",
        Config = { -- QueueData config the player can edit
            Map = "FlowerForest",
            Act = "Act 1",
            Difficulty = "Normal"
        }
    },
    ["Raid"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,

        RequiresMapProgression = true,
        QueueDurationBeforeDestroy = 60,

        RequiredMapType = "Raid",
        Config = {
            Map = "FlowerForest",
            Act = "Act 1",
            Difficulty = "Normal"
        }
    }
}

-- # Maps
for _, folder in script:GetChildren() do
    for _, mapModule in folder:GetChildren() do
        if mapModule:IsA("ModuleScript") then
            if not MapData[mapModule.Name] then
                local data = require(mapModule)
                MapData[mapModule.Name] = data
            end
        end
    end
end

function Maps:GetMapData(mapName)
    return MapData[mapName]
end

function Maps:GetActData(mapName, actName)
    local mapData = self:GetMapData(mapName)
    assert(mapData, `Map data not found for {mapName}`)

    for act, actData in mapData.Acts do
        if act == actName then
            return actData
        end
    end
end

function Maps:GetOrderedMaps(gamemode: string): { [number]: string }
    local maps = {}

    for mapName, mapData in MapData do
        if mapData.MapType == gamemode then
            table.insert(maps, mapName)
        end
    end
    table.sort(maps, function(a, b)
        local dataA, dataB = MapData[a], MapData[b]
        local indexA = dataA and dataA.ProgressionIndex or 100
        local indexB = dataB and dataB.ProgressionIndex or 100

        if indexA ~= indexB then
            return indexA < indexB
        end
        return a < b
    end)
    return maps
end

function Maps:GetOrderedActs(mapName: string): { [number]: string }
    local mapData = Maps:GetMapData(mapName)

    if mapData then
        return mapData.ActProgression
    end
    return {}
end

return Maps
