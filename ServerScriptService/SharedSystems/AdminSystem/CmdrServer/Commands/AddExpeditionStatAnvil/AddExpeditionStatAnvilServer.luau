local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, statName: string, rarity: string, valueRange: number?, isRainbow: boolean?)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(context.Executor)
    if not currentGame or currentGame:GetGamemode() ~= "Expedition" then
        return "Only usable in Expeditions!"
    end

    local valueRange = valueRange or 1
    local value = Information.Expeditions.StatAnvils:GetValueFromRarity(statName, rarity, valueRange)
    local anvilData = Information.Expeditions.StatAnvils:CreateData(statName, value, nil, nil, isRainbow)

    currentGame.GameUpgrades:ApplyAnvil(anvilData, context.Executor)

    return `Applied stat anvil: {value} {statName}`
end
