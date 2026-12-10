local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

return function(context)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(context.Executor)
    if not currentGame or currentGame:GetGamemode() ~= "BossRush" or not currentGame:IsActive() then
        return "You are not in a game!"
    end

    if not currentGame.CurrentGate then
        return "No active gate!"
    end

    currentGame:CompleteGate(currentGame.CurrentGate, "SpawnPart")

    return "success"
end
