local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")

local Utils = require(Shared:WaitForChild("Utils"))

return function(unitModel: Model, replica: ReplicaClient.Replica)
    local stunTrack = nil
    local visualModel = unitModel:FindFirstChild("VisualModel") or unitModel
    local animations = visualModel:FindFirstChild("Animations")
    local stunAnimation = animations and animations:FindFirstChild("Stun")
    if not stunAnimation or not stunAnimation:IsA("Animation") then
        stunAnimation = Assets.Animations.EnemyAnimations.Stun
    end

    replica:OnSet({ "Stunned" }, function(stunData)
        if stunData and not stunTrack then
            -- Utils:StopAllAnimations(visualModel)
            stunTrack = Utils:PlayAnimation(visualModel, stunAnimation, Enum.AnimationPriority.Action4, true)
            -- print(`{unitModel.Name} stunned for:{stunData.Duration} sec!`)
        elseif stunTrack then
            stunTrack:Stop()
            stunTrack = nil
        end
    end)
end
