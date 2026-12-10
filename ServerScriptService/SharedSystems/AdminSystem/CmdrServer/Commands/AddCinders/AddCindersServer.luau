local Nodes = require("@game/ReplicatedStorage/Nodes")

return function(_context, player: Player, amount: number)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    local cinders = currentGame and currentGame.Cinders
    if not cinders then
        return `{player.Name} is not in a started Winter match`
    end

    cinders:Give(player, amount)
    local owner = if cinders.IsShared then "The team pool" else player.Name
    return `{owner} now has {cinders:Get(player)} Cinders`
end
