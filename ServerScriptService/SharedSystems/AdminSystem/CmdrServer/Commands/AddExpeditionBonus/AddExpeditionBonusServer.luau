local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, bonusKey: string)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(context.Executor)
    if not currentGame or currentGame:GetGamemode() ~= "Expedition" then
        return "Only usable in Expeditions!"
    end

    if not bonusKey then
        return "Please provide a bonus key!"
    end

    currentGame.GameUpgrades:ApplyBonus(bonusKey)

    return `Applied bonus: {bonusKey}`
end
