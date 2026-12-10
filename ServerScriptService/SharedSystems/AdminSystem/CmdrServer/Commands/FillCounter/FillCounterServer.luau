local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, unitName: string, amount: number?)
    local player = context.Executor
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame then
        return `Player {player.Name} is not in a game`
    end

    local gamePlayer = currentGame:GetGamePlayer(player)
    if not gamePlayer then
        return `Player class not found for {player.Name}`
    end

    for _, unit in gamePlayer:GetGameUnits() do
        if unitName ~= "All" and unitName ~= unit:GetUnitName() then
            continue
        end

        for _, meter in unit:GetCounters() do
            local maxValue = amount or meter:GetMaxValue() or 1
            meter:Add(maxValue)
        end
    end

    return "Success"
end
