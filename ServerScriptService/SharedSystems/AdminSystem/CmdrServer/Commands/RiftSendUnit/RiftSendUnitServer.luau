local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Nodes = require(ReplicatedStorage.Nodes)
local Gates = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Rift.StarrkRift.Gates)

return function(context, pathIndex: number, unitName: string)
    local player = context.Executor
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame or currentGame:GetGamemode() ~= "Rift" then
        return "Only usable in a rift"
    end
    if not currentGame.Gates then
        return "This rift has no gates"
    end

    local gamePlayer = currentGame:GetGamePlayer(player)
    if not gamePlayer then
        return "You are not in this match"
    end

    local loweredName = string.lower(unitName)
    local unitId = nil
    for placedUnitId, unit in gamePlayer.GameUnits do
        if placedUnitId == unitName then
            unitId = placedUnitId
            break
        end
        local unitData = unit:GetUnitData()
        local asset = unitData and unitData.Asset
        if typeof(asset) == "string" and string.lower(asset) == loweredName then
            unitId = placedUnitId
            break
        end
    end

    if not unitId then
        return `No placed unit named {unitName}`
    end
    if not Gates.SendUnit(currentGame, player, pathIndex, unitId) then
        return `No open gate on path {pathIndex}`
    end
    return `Sent {unitName} into path {pathIndex}`
end
