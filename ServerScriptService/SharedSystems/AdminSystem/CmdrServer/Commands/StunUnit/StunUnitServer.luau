local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, unitName: string, duration: number?)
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

        unit:Stun({ Duration = duration })
    end

    return "Success"
end
