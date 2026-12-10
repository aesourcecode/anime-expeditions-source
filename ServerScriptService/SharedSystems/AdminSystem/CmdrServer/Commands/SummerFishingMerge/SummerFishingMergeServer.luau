local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, unitName: string)
    local player = context.Executor
    local gamePlayer = Nodes.GET_GAME_PLAYER:InvokeSelf(player)
    if not gamePlayer or not gamePlayer.MergeGameUnit then
        return "Not in a Summer Fishing game."
    end
    for id, unit in gamePlayer.GameUnits do
        if unit:GetUnitName() ~= unitName then
            continue
        end
        local success = gamePlayer:MergeGameUnit(id)
        if success then
            return `Merged {unitName} [{id}] successfully.`
        end
        return `Merge failed for {unitName} [{id}].`
    end
    return `No placed unit named {unitName} found.`
end
