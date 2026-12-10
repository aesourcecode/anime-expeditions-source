local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

local function getAssetData(currentGame, itemName: string, traitName: string?)
    if itemName == "ExpeditionRepair" then
        return {
            Asset = itemName,
            Health = currentGame:GetBaseMaxHealth()
        }
    end

    if itemName == "ExpeditionTome" then
        local trait = traitName or Nodes.ROLL_TRAIT_MIN_RARITY:InvokeSelf("Legendary")
        local traitInfo = Information.Traits:GetTraitInfo(trait)

        return {
            Asset = itemName,
            Trait = trait,
            Rarity = traitInfo.Rarity
        }
    end

    return {
        Asset = itemName
    }
end

return function(_context, player: Player, itemName: string, amount: number?, traitName: string?)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame or currentGame:GetGamemode() ~= "Expedition" then
        return `{player.Name} is not in an Expedition!`
    end

    local gamePlayer = currentGame:GetGamePlayer(player)
    if not gamePlayer then
        return `Could not find expedition player for {player.Name}`
    end

    local itemAmount = amount or 1
    local assetData = getAssetData(currentGame, itemName, traitName)
    local itemId = gamePlayer.HotbarClass:AddItem(assetData, itemAmount)

    if not itemId then
        return `{player.Name}'s expedition hotbar is full!`
    end

    return `Added {itemAmount}x {itemName} to {player.Name}'s expedition hotbar`
end
