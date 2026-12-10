local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)

local function addTraitTome(gamePlayer, amount: number, traitName: string?)
    for _ = 1, amount do
        local trait = traitName or Nodes.ROLL_TRAIT_MIN_RARITY:InvokeSelf("Legendary")
        local traitInfo = Information.Traits:GetTraitInfo(trait)

        local itemId = gamePlayer.HotbarClass:AddItem({
            Asset = "ExpeditionTome",
            Trait = trait,
            Rarity = traitInfo.Rarity
        }, 1)

        if not itemId then
            return false
        end
    end

    return true
end

return function(_context, player: Player, itemName: string, amount: number?, traitName: string?)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame or not currentGame.GrantFishingReward then
        return `{player.Name} is not in Tidal Siege!`
    end

    local gamePlayer = currentGame:GetGamePlayer(player)
    if not gamePlayer then
        return `Could not find game player for {player.Name}`
    end

    local itemAmount = amount or 1

    if itemName == "ExpeditionTome" and traitName then
        if not addTraitTome(gamePlayer, itemAmount, traitName) then
            return `{player.Name}'s hotbar is full!`
        end

        return `Added {itemAmount}x ExpeditionTome ({traitName}) to {player.Name}'s hotbar`
    end

    local hasGranted = currentGame:GrantFishingReward(player, nil, {
        Asset = itemName,
        Amount = itemAmount
    })

    if not hasGranted then
        return `Failed to add {itemName} to {player.Name}'s hotbar (hotbar may be full)`
    end

    return `Added {itemAmount}x {itemName} to {player.Name}'s hotbar`
end
