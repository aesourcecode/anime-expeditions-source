local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)

return function(player: Player, maid: Maid.Class)
    maid:GiveTask(Nodes.FISHING_GET_PARAMETERS:Connect(function(
        receivedPlayer: Player,
        rewardEntry: Types.RewardEntry,
        parameters: Types.FishingParameters
    )
        if receivedPlayer ~= player then
            return
        end
        parameters.SkipMinigame = true
    end))

    maid:GiveTask(Nodes.FISHING_GET_VARIANT_CHANCE:Connect(function(receivedPlayer: Player)
        if receivedPlayer ~= player then
            return
        end
        return 0.05
    end))
end
