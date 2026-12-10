local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return function(registry)
    local enemyTypes = {}

    for gamemodeName, gamemodeMaps in Information.Maps.MapData do
        if type(gamemodeMaps) ~= "table" then
            continue
        end

        for mapName, mapData in gamemodeMaps do
            if type(mapData) ~= "table" then
                continue
            end
            if not mapData.EnemyTypes then
                continue
            end

            for enemyType in mapData.EnemyTypes do
                if not table.find(enemyTypes, enemyType) then
                    table.insert(enemyTypes, enemyType)
                end
            end
        end
    end
    table.sort(enemyTypes)

    registry:RegisterType("enemyType", registry.Cmdr.Util.MakeEnumType("enemyType", enemyTypes))
end
