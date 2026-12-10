local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Players = game:GetService("Players")

return function(context, userId, paymentName)
    local player = Players:GetPlayerByUserId(userId)

    if not player then
        Nodes.SEND_DATA_MESSAGE:FireSelf(tostring(userId), {
            Type = "GamePayment",
            GamePayment = paymentName
        })
        return `Gave payment to offline user`
    end

    Nodes.GRANT_PLAYER_GAME_PAYMENT:InvokeSelf(player, paymentName)

    return `Gave payment to {player.Name}`
end
