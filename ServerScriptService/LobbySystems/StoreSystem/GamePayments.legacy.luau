local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local GamePayments = require(ReplicatedStorage.Shared.Information.GamePayments)

-- Stupid guys want payments
Nodes.GRANT_PLAYER_GAME_PAYMENT:IgnoreClient()
Nodes.GRANT_PLAYER_GAME_PAYMENT:Connect(function(player: Player, gamePayment: string)
    local payment = gamePayment and GamePayments[gamePayment]
    if not payment then
        return
    end

    local source: Types.RewardSource = { SourceType = "Game Payment" }
    Nodes.GRANT_REWARDS:InvokeSelf(player, payment, nil, source)
end)
