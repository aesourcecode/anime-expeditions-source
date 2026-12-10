local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

return function(player: Player, maid: Maid.Class)
    local playerClass = PlayerClasses[player]
    local equippedRodId, rodData = playerClass:GetEquippedFishingRod()

    maid:GiveTask(Nodes.FISHING_GET_PARAMETERS:Connect(function(
        receivedPlayer: Player,
        rewardEntry: Types.RewardEntry,
        parameters: Types.FishingParameters
    )
        if receivedPlayer ~= player then
            return
        end
        parameters.HasTreasureChests = true
    end))

    maid:GiveTask(Nodes.FISHING_RESULT_SET:Connect(function(
        receivedPlayer: Player,
        success: boolean,
        rewardEntry: Types.RewardEntry,
        fishingRodData: Types.AssetData,
        rodInfo: Types.AssetInfo,
        extraData: {}
    )
        if receivedPlayer ~= player then
            return
        end

        -- Idk, i dont rlly like this Reasons: its "Corrupt", doesnt rlly fit rod, also,
        -- its exploitable, so this could be very op if just succeeding all the time Also,
        -- the only fail condition, only affects the event gamemode
        if not success then
        else
            -- local extraReward = Nodes.GET_FISHING_REWARD:InvokeSelf(player, rodInfo) if
            -- extraReward then Nodes.GRANT_FISHING_REWARD:FireSelf(player, rodInfo,
            -- fishingRodData, extraReward, { NoRecord = true, }) end
        end
    end))
end
