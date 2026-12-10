local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, unitName: string)
    local player = context.Executor
    local gamePlayer = Nodes.GET_GAME_PLAYER:InvokeSelf(player)
    if not gamePlayer then
        return "Not in a game."
    end
    if not gamePlayer.GetMockUnitData then
        return "Not in a Summer Fishing game."
    end
    local unitData = gamePlayer:GetMockUnitData(unitName)
    if not unitData then
        return `Failed to create unit data for {unitName}.`
    end
    gamePlayer.HotbarClass:AddItem(unitData)
    return `Put {unitName} into {player.Name}'s hotbar.`
end
