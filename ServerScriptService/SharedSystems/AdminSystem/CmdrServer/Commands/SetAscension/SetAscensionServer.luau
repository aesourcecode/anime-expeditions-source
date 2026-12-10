local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, unitName, level)
    local replica = Nodes.GET_PLAYER_REPLICA:InvokeSelf(player)
    for unitId, unitData in replica.Data.UnitData do
        if unitName == "All" or unitData.Asset == unitName then
            replica:Set({ "UnitData", unitId, "Ascension" }, level)
        end
    end

    return `Success`
end
