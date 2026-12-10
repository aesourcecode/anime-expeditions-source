local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context)
    local player = context.Executor
    local gamePlayer = Nodes.GET_GAME_PLAYER:InvokeSelf(player)
    if not gamePlayer then
        return "Not in a game."
    end
    if not gamePlayer.GetMergeState then
        return "Not in a Summer Fishing game"
    end
    local lines = {}
    for id, unit in gamePlayer.GameUnits do
        local state = gamePlayer:GetMergeState(id)
        local partnerStr = state.PartnerIds and table.concat(state.PartnerIds, ", ") or "none"
        table.insert(
            lines,
            `{unit:GetUnitName()} [{id}] star={state.FusionStar} canMerge={state.CanMerge} partners=[{partnerStr}] reason={state.Reason or ""}`
        )
    end
    if #lines == 0 then
        return "No placed units."
    end
    return table.concat(lines, "\n")
end
