local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context)
    local player = context.Executor
    local gamePlayer = Nodes.GET_GAME_PLAYER:InvokeSelf(player)
    if not gamePlayer then
        return "Not in a game."
    end
    local lines = {}
    for id, unit in gamePlayer.GameUnits do
        local stats = unit.Replica.Data.CurrentStats
        table.insert(
            lines,
            `{unit:GetUnitName()} [{id}] star={unit:GetAttribute("FusionStar")} upgrade={unit.Replica.Data.Upgrade} DMG={stats.Damage} SPA={stats.SPA} RNG={stats.Range}`
        )
    end
    if #lines == 0 then
        return "No placed units."
    end
    return table.concat(lines, "\n")
end
