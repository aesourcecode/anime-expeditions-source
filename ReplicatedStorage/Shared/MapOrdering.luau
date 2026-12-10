--[[

MapOrdering

Orders map names by progression and then alphabetically without loading game catalogs or
mutating their data. Missing progression indices retain the catalog's legacy rank.

--]]

const t = require("@packages/t")
const MapOrdering = {}

function MapOrdering.getOrderedMaps(
    mapData: { [string]: { [string]: { ProgressionIndex: number? } } },
    gamemode: string
): { string }
    assert(t.table(mapData))
    assert(t.string(gamemode))

    const gamemodeMaps = mapData[gamemode] or {}
    const maps = {}
    for mapName in gamemodeMaps do
        table.insert(maps, mapName)
    end
    table.sort(maps, function(a, b)
        const dataA, dataB = gamemodeMaps[a], gamemodeMaps[b]
        const indexA = dataA and dataA.ProgressionIndex or 100
        const indexB = dataB and dataB.ProgressionIndex or 100
        if indexA ~= indexB then
            return indexA < indexB
        end
        return a < b
    end)
    return maps
end

return MapOrdering
