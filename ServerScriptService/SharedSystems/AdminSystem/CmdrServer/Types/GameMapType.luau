local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)

return function(registry)
    local values = { "All" }

    for gamemodeName, gamemodeMaps in Information.Maps.MapData do
        for mapName in gamemodeMaps do
            if table.find(values, mapName) then
                continue
            end
            table.insert(values, mapName)
        end
    end

    Nodes.MAP_LOADED:Connect(function(gamemode: string, mapName: string)
        if not table.find(values, mapName) then
            table.insert(values, mapName)
        end
    end)

    registry:RegisterType("gameMap", registry.Cmdr.Util.MakeEnumType("gameMap", values))
end
