local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, unitName, level)
    local replica = Nodes.GET_PLAYER_REPLICA:InvokeSelf(player)

    for unitId, unitData in replica.Data.UnitData do
        if unitName == "All" or unitData.Asset == unitName then
            local totalExp = Information.UnitLevelInfo:GetTotalLevelEXP(level)
            Nodes.UNIT_SET_EXP:InvokeSelf(player, unitId, totalExp)
        end
    end

    return `Level: {unitName} successfully set to level {level}`
end
