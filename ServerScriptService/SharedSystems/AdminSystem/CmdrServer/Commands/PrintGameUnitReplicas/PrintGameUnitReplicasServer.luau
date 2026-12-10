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

    local lines = {
        `--- Game unit replicas for {targetPlayer.Name} ({targetPlayer.UserId}) ---`,
        `GameID: {currentGame.GameID} | Gamemode: {currentGame:GetGamemode()}`,
        `PlacementCounts: {Encode(gamePlayer.Replica.Data.PlacementCounts)}`,
        ""
    }

    local unitCount = 0
    for gameUnitId, unit in gamePlayer.GameUnits do
        unitCount += 1
        local replicaData = unit.Replica and unit.Replica.Data
        table.insert(lines, `[{unitCount}] {unit:GetUnitName()} id={gameUnitId}`)
        table.insert(lines, Encode(replicaData))
        table.insert(lines, "")
    end

    if unitCount == 0 then
        table.insert(lines, "No placed game units.")
    else
        table.insert(lines, `Total: {unitCount}`)
    end
    table.insert(lines, "---")

    print(table.concat(lines, "\n"))
    return table.concat(lines, "\n")
end
