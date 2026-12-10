local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, upgradeName: string)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(context.Executor)
    if not currentGame or currentGame:GetGamemode() ~= "Expedition" then
        return "Only usable in Expeditions!"
    end

    local upgradeKey = nil
    for key, data in Information.GameUpgradesInfo.Cards do
        if key == upgradeName or data.Name == upgradeName then
            upgradeKey = key
            break
        end
    end

    if not upgradeKey then
        return `Unable to find upgrade: {upgradeName}`
    end

    currentGame.GameUpgrades:ApplyCard(upgradeKey)
    return `Applied upgrade: {upgradeKey}`
end
