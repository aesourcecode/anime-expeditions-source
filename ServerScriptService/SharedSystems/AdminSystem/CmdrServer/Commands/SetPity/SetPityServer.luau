local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerClasses = require(game.ServerStorage.Modules.PlayerClasses)
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, unitName, trait, value)
    local replica = Nodes.GET_PLAYER_REPLICA:InvokeSelf(player)
    local playerClass = PlayerClasses[player]

    if not playerClass then
        return "data still loading"
    end

    for unitId, unitData in replica.Data.UnitData do
        if unitName == "All" or unitData.Asset == unitName then
            local unitData = playerClass:GetUnitData(unitId)
            local pityData = unitData.TraitPity or {}
            pityData[trait] = value

            playerClass:Set({ "UnitData", unitId, "TraitPity" }, pityData)
        end
    end

    return `success`
end
