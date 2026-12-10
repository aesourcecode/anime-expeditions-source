local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, unitName, traitName)
    local replica = Nodes.GET_PLAYER_REPLICA:InvokeSelf(player)
    for unitId, unitData in replica.Data.UnitData do
        if unitName == "All" or unitData.Asset == unitName then
            local trait = if traitName == "None" then nil else traitName
            replica:Set({ "UnitData", unitId, "Trait" }, trait)
        end
    end

    return `Trait: {traitName} successfully added`
end
