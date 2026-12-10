local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local previousFishingState = {}

ReplicaClient.OnNew("SessionData", function(replica: ReplicaClient.Replica)
    local fishingState = replica.Data.FishingState or {}

    for key, value in fishingState do
        previousFishingState[key] = value
    end

    if fishingState.EquippedRodId then
        Nodes.FISHING_STATE_CHANGED:FireSelf(
            fishingState,
            { "FishingState", "EquippedRodId" },
            fishingState.EquippedRodId,
            nil
        )
    end

    replica.Maid:Add(replica:OnChange(function(action, path)
        if path[1] ~= "FishingState" or not path[2] then
            return
        end

        local key = path[2]
        local newValue = replica.Data.FishingState[key]
        local oldValue = previousFishingState[key]
        previousFishingState[key] = newValue

        Nodes.FISHING_STATE_CHANGED:FireSelf(replica.Data.FishingState, path, newValue, oldValue)
    end))
end)
