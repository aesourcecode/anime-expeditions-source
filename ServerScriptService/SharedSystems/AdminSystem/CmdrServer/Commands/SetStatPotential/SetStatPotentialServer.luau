local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, unitName, stat, grade, range)
    local replica = Nodes.GET_PLAYER_REPLICA:InvokeSelf(player)

    for unitId, unitData in replica.Data.UnitData do
        if unitName == "All" or unitData.Asset == unitName then
            if not unitData.StatPotential then
                replica:Set({ "UnitData", unitId, "StatPotential" }, {})
            end
            if stat == "All" then
                for _, stat in { "Damage", "SPA", "Range" } do
                    replica:SetValues({ "UnitData", unitId, "StatPotential", stat }, {
                        Potential = grade,
                        Range = range or 0
                    })
                end
            else
                replica:SetValues({ "UnitData", unitId, "StatPotential", stat }, {
                    Potential = grade,
                    Range = range or 0
                })
            end
        end
    end

    return `Stat Potential: {stat} successfully set to {grade}`
end
