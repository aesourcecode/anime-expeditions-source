local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, newLevel: number)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(context.Executor)
    if not currentGame or currentGame:GetGamemode() ~= "Expedition" then
        return "Only usable in Expeditions!"
    end

    local currentLevel = currentGame.MapClass:GetPayloadLevel()
    if newLevel > currentLevel then
        for level = currentLevel + 1, newLevel do
            currentGame.MapClass.LevelReached:Fire(level)
        end
    end
    currentGame.MapClass:SetPayloadLevel(newLevel)
    return "Success"
end
