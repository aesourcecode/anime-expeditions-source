local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)

local function Encode(value: any): string
    local success, encoded = pcall(function()
        return HttpService:JSONEncode(value)
    end)
    if success then
        return encoded
    end
    return tostring(value)
end

return function(context, player: Player?)
    local targetPlayer = player or context.Executor
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(targetPlayer)
    if not currentGame then
        return `{targetPlayer.Name} is not in a game.`
    end

    local gamePlayer = currentGame:GetGamePlayer(targetPlayer)
    if not gamePlayer then
        return `No GamePlayer for {targetPlayer.Name}`
    end

    local replicaData = gamePlayer.Replica and gamePlayer.Replica.Data
    local lines = {
        `--- GamePlayer replica for {targetPlayer.Name} ({targetPlayer.UserId}) ---`,
        `GameID: {currentGame.GameID} | Gamemode: {currentGame:GetGamemode()}`,
        `ReplicaId: {gamePlayer.Replica and gamePlayer.Replica.Id}`,
        "",
        Encode(replicaData),
        "---"
    }

    local output = table.concat(lines, "\n")
    print(output)
    return output
end
