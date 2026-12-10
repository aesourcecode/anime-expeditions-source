local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local PlayerClasses = require(game.ServerStorage.Modules.PlayerClasses)

return function(context, player, unitName: string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Player Class not found"
    end

    local evolvedUnitName = Information.Evolutions:GetFirstEvolvedUnit(unitName)
    local requirements = Information.Evolutions:GetRecipe(evolvedUnitName)

    for _, assetInfo in requirements.Requirements do
        local itemName = assetInfo.Asset
        local amount = assetInfo.Amount or 1
        local assetType = Information:GetAssetType(itemName)
        if assetType ~= "Item" then
            continue
        end

        playerClass:AddItem(itemName, amount, math.huge)
    end

    return "success"
end
