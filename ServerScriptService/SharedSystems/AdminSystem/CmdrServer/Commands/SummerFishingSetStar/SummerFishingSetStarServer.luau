local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, unitName: string, fusionStar: number)
    local player = context.Executor
    local gamePlayer = Nodes.GET_GAME_PLAYER:InvokeSelf(player)
    if not gamePlayer then
        return "Not in a game."
    end
    if not gamePlayer.SetFusionStar then
        return "Not in a Summer Fishing game."
    end
    local count = 0
    local isAll = unitName == "All"
    for _, unit in gamePlayer.GameUnits do
        if not isAll and unit:GetUnitName() ~= unitName then
            continue
        end
        gamePlayer:SetFusionStar(unit, fusionStar)
        count += 1
    end
    return `Set FusionStar to {fusionStar} on {count} unit(s).`
end
