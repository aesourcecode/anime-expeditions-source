local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")

local Utils = require(Shared:WaitForChild("Utils"))

return function(enemyModel: Model, replica: ReplicaClient.Replica)
    local stunTrack = nil

    replica:OnSet({ "Stunned" }, function(newValue)
        if not enemyModel or not enemyModel.Parent then
            return
        end
        local replicaData = replica.Data

        if newValue and not stunTrack then
            stunTrack = Utils:PlayAnimation(
                enemyModel,
                Assets.Animations.EnemyAnimations.Stun,
                Enum.AnimationPriority.Action4,
                true
            )
        elseif stunTrack then
            stunTrack:Stop()
            stunTrack = nil
        end
    end)
end
