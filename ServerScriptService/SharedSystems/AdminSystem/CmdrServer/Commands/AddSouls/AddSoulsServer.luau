local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)

return function(_context, player: Player, amount: number)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    local state = currentGame and currentGame.SoulFurnaceState
    if not state then
        return `{player.Name} is not in Soul Furnace!`
    end

    local wallet = state.Wallets[tostring(player.UserId)]
    if not wallet then
        return `Could not find a souls wallet for {player.Name}`
    end

    wallet.Souls = math.clamp(wallet.Souls + amount, 0, state.Config.MaxSafeInteger)
    currentGame:ReplicateSoulFurnace()
    if currentGame.ScheduleAutoForge then
        currentGame:ScheduleAutoForge(player)
    end
    return `{player.Name} now has {wallet.Souls} souls`
end
